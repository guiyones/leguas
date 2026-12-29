require "test_helper"

class User::Journey::ProfileTest < ActiveSupport::TestCase
  # Metade do nome, a 16 px de altura, com folga.
  HERE_WIDTH = 100
  FINISHED_WIDTH = 114
  SECTION_WIDTH = 180
  # O raio do anel, com a linha dele.
  RING_RADIUS = 13
  # O botão do Strava, no topo, visto do quadro do perfil.
  BUTTON_LEFT = 1120
  BUTTON_BOTTOM = -9

  setup { @user = users(:viajante) }

  test "o desenho é o do mockup: os mesmos pontos para os mesmos km" do
    profile = profile_at(BigDecimal("26.3"))

    assert_equal [ 72, 143.6 ], profile.point_at(0).map { it.round(1) }
    assert_equal [ 194.9, 137.8 ], profile.point_at(30).map { it.round(1) }
    assert_equal [ 998.0, 17.9 ], profile.point_at(226).map { it.round(1) }
    assert_equal [ 1252, 179.1 ], profile.point_at(288).map { it.round(1) }
    assert_equal [ 180, 114 ], profile.here.map(&:round)
    assert_equal [ 180, 61, "middle" ], [ profile.here_label.x.round, profile.here_label.y.round, profile.here_label.anchor ]
  end

  test "no pé da festa os mesmos km caem no quadro de lá, de ponta a ponta" do
    travel_to Date.new(2027, 1, 20).noon
    walk_steady_from Date.new(2027, 1, 4), 85
    profile = User::Journey::Profile.new(User::Journey.new(@user, world: World.current), frame: User::Journey::Profile::CELEBRATION)

    assert_equal 0, profile.point_at(0).first
    assert_equal [ 1071.9, 20.0 ], profile.point_at(226).map { it.round(1) }
    assert_equal 1366, profile.point_at(288).first
    assert_match(/ 200 L0(\.0)? 200Z\z/, profile.walked.first.area)
  end

  test "o trecho andado vai do começo até onde ele está" do
    travel_to Date.new(2027, 1, 20).noon
    assert_empty walked_profile.walked

    walk_steady_from Date.new(2027, 1, 4), 85   # 26,3 km no mapa
    stretches = walked_profile.walked
    assert_equal [ false ], stretches.map(&:trip)
    assert_match(/\AM72\.0 143\.6 L77\.7 129\.7 .*L179\.8 114\.\d\z/, stretches.first.line)
    assert_match(/\AM72\.0 143\.6 .*L179\.8 114\.\d L179\.8 214 L72\.0 214Z\z/, stretches.first.area)
  end

  test "viagem com o treino incompleto: a linha tem um vão, e as cidades puladas não contam" do
    travel_to Date.new(2027, 5, 4).noon
    walk_steady_from Date.new(2027, 1, 4), 350   # 108,4 km no mapa
    walk_on @user, 21, on: Date.new(2027, 5, 2)
    walk_on @user, 24, on: Date.new(2027, 5, 3)
    profile = walked_profile

    assert_equal [ false, true ], profile.walked.map(&:trip)
    training, trip = profile.walked.map { ends_of(it.line) }
    assert_equal [ x_of(profile, 0), x_of(profile, BigDecimal(350) * 161 / 520) ], training
    assert_equal [ x_of(profile, 161), x_of(profile, 206) ], trip
    assert_equal profile.point_at(206), profile.here

    assert_equal [ "Tocos do Moji", "Estiva", "Consolação" ], profile.stops.reject(&:passed).map(&:name).first(3)
    assert_equal [ "Borda da Mata", "Paraisópolis", "Luminosa" ], profile.stops.select(&:passed).map(&:name).last(3)
  end

  test "viagem com o treino completo: a linha passa por Consolação sem vão" do
    travel_to Date.new(2027, 5, 2).noon
    walk_steady_from Date.new(2027, 1, 4), 520
    assert_equal [ [ x_of(walked_profile, 0), x_of(walked_profile, 161) ] ], walked_profile.walked.map { ends_of(it.line) }

    walk_on @user, 21, on: Date.new(2027, 5, 2)
    training, trip = walked_profile.walked.map { ends_of(it.line) }
    assert_equal training.last, trip.first
    assert_equal x_of(walked_profile, 182), trip.last
    assert_equal "Paraisópolis", walked_profile.stops.select(&:passed).last.name
    assert_equal 12, walked_profile.stops.count(&:passed)
  end

  test "uma área por parte da rota: o treino e a viagem" do
    training, trip = profile_at(0).sections

    assert_not training.trip
    assert_match(/\AM72\.0 143\.6 .*L731\.7 118\.8 L731\.7 214 L72\.0 214Z\z/, training.area)
    assert trip.trip
    assert_match(/\AM731\.7 118\.8 .*L1252\.0 179\.1 L1252\.0 214 L731\.7 214Z\z/, trip.area)
  end

  test "as cidades são a partida e os 16 marcos, com as já alcançadas marcadas" do
    travel_to Date.new(2027, 1, 20).noon
    assert_equal [ "Águas da Prata" ], walked_profile.stops.select(&:passed).map(&:name)

    walk_steady_from Date.new(2027, 1, 4), 97   # 30 km no mapa
    stops = walked_profile.stops

    assert_equal 17, stops.size
    assert_equal [ "Águas da Prata", "start" ], [ stops.first.name, stops.first.landmark.key ]
    assert_equal [ "Águas da Prata", "Andradas" ], stops.select(&:passed).map(&:name)
  end

  # Antes e depois do fim, que troca a legenda da seta por uma mais comprida. A folga é o quanto ela pode passar do quadro.
  { "2027-02-10" => [ HERE_WIDTH, 20 ], "2027-05-08" => [ FINISHED_WIDTH, 36 ] }.each do |date, (here_width, slack)|
    test "em #{date}, em nenhum km da rota as legendas batem uma na outra, saem do quadro ou entram no morro" do
      travel_to Date.parse(date).noon

      0.step(288, 0.5) do |km|
        profile = profile_at(BigDecimal(km.to_s))
        here = box(profile.here_label, here_width)
        sections = profile.sections.map { box(it.label, SECTION_WIDTH) }

        [ here, *sections ].combination(2) { |one, other| assert_not overlap?(one, other), "legendas batem no km #{km}" }
        assert_operator here[:left], :>=, 0, "km #{km}"
        assert_operator here[:right], :<=, User::Journey::Profile::WIDTH + slack, "km #{km}"
        assert here[:right] < BUTTON_LEFT || here[:top] > BUTTON_BOTTOM, "legenda no botão do Strava no km #{km}"
        [ here, *sections ].each { |label| assert_operator highest_ground(profile, label), :>=, label[:bottom], "legenda no morro no km #{km}" }
      end
    end

    # O anel branco sai em volta da cidade escolhida, e qualquer uma pode ser.
    test "em #{date}, em nenhum km da rota a legenda da seta encosta no anel de uma cidade" do
      travel_to Date.parse(date).noon

      touching = 0.step(288, 0.5).flat_map do |km|
        profile = profile_at(BigDecimal(km.to_s))
        here = box(profile.here_label, here_width)
        World.current.places.select { overlap?(here, ring(*profile.point_at(it.world_km))) }.map { "#{it.name} no km #{km}" }
      end

      assert_empty touching
    end
  end

  test "a legenda da seta diz onde ele está e, terminada, até onde foi" do
    travel_to Date.new(2027, 5, 7).noon
    assert_equal "Você está aqui", profile_at(283).here_text

    travel_to Date.new(2027, 5, 8).noon
    assert_equal "Seus km até o fim", profile_at(283).here_text
    # Como no mockup semana-terminada.html.
    assert_equal [ BigDecimal("1231.5"), "middle" ], [ profile_at(283).here_label.x.round(1).to_d, profile_at(283).here_label.anchor ]
  end

  test "mundo pequeno, sem viagem nem cidade de partida, também desenha" do
    data = world_data("02_beta").merge("starts_on" => Date.new(2030, 1, 7))
    world = World.new([ data ], pilgrimage: { "name" => "X", "year" => 2030, "ends_on" => Date.new(2030, 3, 1), "altitudes" => [ [ 0, 500 ], [ 70, 500 ] ] })
    profile = User::Journey::Profile.new(User::Journey.new(@user, world: world))

    assert_equal [ "Marco B2" ], profile.stops.map(&:name)
    assert profile.point_at(35).none?(&:nan?)
  end

  private
    JourneyAt = Data.define(:world, :position_km)

    def profile_at(km) = User::Journey::Profile.new(JourneyAt.new(world: World.current, position_km: km))

    def walked_profile = User::Journey::Profile.new(User::Journey.new(@user.reload, world: World.current))

    # No máximo 10 km por dia, a partir da data.
    def walk_steady_from(date, total_km)
      total_km.step(1, -10).with_index { |remaining, index| walk_on @user, [ remaining, 10 ].min, on: date + index }
    end

    def x_of(profile, km) = profile.point_at(km).first.round(1)

    # O x do primeiro e o do último ponto de uma linha.
    def ends_of(line) = line.scan(/[ML](\S+) /).flatten.map(&:to_f).values_at(0, -1)

    def box(label, width)
      left = { "middle" => label.x - width / 2, "end" => label.x - width, "start" => label.x }.fetch(label.anchor)
      { left: left, right: left + width, top: label.y - 12, bottom: label.y + 4 }
    end

    def ring(x, y)
      { left: x - RING_RADIUS, right: x + RING_RADIUS, top: y - RING_RADIUS, bottom: y + RING_RADIUS }
    end

    def overlap?(one, other)
      one[:left] < other[:right] && other[:left] < one[:right] && one[:top] < other[:bottom] && other[:top] < one[:bottom]
    end

    def highest_ground(profile, label)
      0.step(288, 0.5).map { profile.point_at(it) }.select { |x, _| x.between?(label[:left], label[:right]) }.map(&:last).min || User::Journey::Profile::HEIGHT
    end
end
