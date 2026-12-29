require "test_helper"

class User::Journey::ProfileTest < ActiveSupport::TestCase
  # Metade do nome, a 16 px de altura, com folga.
  HERE_WIDTH = 100
  SECTION_WIDTH = 180
  # O botão do Strava, no topo, visto do quadro do perfil.
  BUTTON_LEFT = 1120
  BUTTON_BOTTOM = -9

  test "o desenho é o do mockup: os mesmos pontos para os mesmos km" do
    profile = profile_at(BigDecimal("26.3"))

    assert_equal [ 72, 143.6 ], profile.point_at(0).map { it.round(1) }
    assert_equal [ 194.9, 137.8 ], profile.point_at(30).map { it.round(1) }
    assert_equal [ 998.0, 17.9 ], profile.point_at(226).map { it.round(1) }
    assert_equal [ 1252, 179.1 ], profile.point_at(288).map { it.round(1) }
    assert_equal [ 180, 114 ], profile.here.map(&:round)
    assert_equal [ 180, 61, "middle" ], [ profile.here_label.x.round, profile.here_label.y.round, profile.here_label.anchor ]
  end

  test "o trecho andado vai do começo até onde ele está" do
    assert_empty profile_at(0).walked_line

    line = profile_at(BigDecimal("26.3")).walked_line
    assert_match(/\AM72\.0 143\.6 L77\.7 129\.7 /, line)
    assert_match(/L179\.8 114\.4\z/, line)
  end

  test "uma área por parte da rota: o treino e a viagem" do
    training, trip = profile_at(0).sections

    assert_not training.trip
    assert_match(/\AM72\.0 143\.6 .*L731\.7 118\.8 L731\.7 214 L72\.0 214Z\z/, training.area)
    assert trip.trip
    assert_match(/\AM731\.7 118\.8 .*L1252\.0 179\.1 L1252\.0 214 L731\.7 214Z\z/, trip.area)
  end

  test "as cidades são a partida e os 16 marcos, com as já alcançadas marcadas" do
    stops = profile_at(30).stops

    assert_equal 17, stops.size
    assert_equal [ "Águas da Prata", nil ], [ stops.first.name, stops.first.landmark ]
    assert_equal [ "Águas da Prata", "Andradas" ], stops.select(&:passed).map(&:name)
  end

  test "em nenhum km da rota as legendas batem uma na outra, saem do quadro ou entram no morro" do
    0.step(288, 0.5) do |km|
      profile = profile_at(BigDecimal(km.to_s))
      here = box(profile.here_label, HERE_WIDTH)
      sections = profile.sections.map { box(it.label, SECTION_WIDTH) }

      [ here, *sections ].combination(2) { |one, other| assert_not overlap?(one, other), "legendas batem no km #{km}" }
      assert_operator here[:left], :>=, 0, "km #{km}"
      assert_operator here[:right], :<=, User::Journey::Profile::WIDTH + 20, "km #{km}"
      assert here[:right] < BUTTON_LEFT || here[:top] > BUTTON_BOTTOM, "legenda no botão do Strava no km #{km}"
      [ here, *sections ].each { |label| assert_operator highest_ground(profile, label), :>=, label[:bottom], "legenda no morro no km #{km}" }
    end
  end

  test "mundo pequeno, sem viagem nem cidade de partida, também desenha" do
    data = world_data("02_beta").merge("starts_on" => Date.new(2030, 1, 7))
    world = World.new([ data ], pilgrimage: { "name" => "X", "year" => 2030, "ends_on" => Date.new(2030, 3, 1), "altitudes" => [ [ 0, 500 ], [ 70, 500 ] ] })
    profile = User::Journey::Profile.new(User::Journey.new(users(:viajante), world: world))

    assert_equal [ "Marco B2" ], profile.stops.map(&:name)
    assert profile.point_at(35).none?(&:nan?)
  end

  private
    JourneyAt = Data.define(:world, :position_km)

    def profile_at(km) = User::Journey::Profile.new(JourneyAt.new(world: World.current, position_km: km))

    def box(label, width)
      left = { "middle" => label.x - width / 2, "end" => label.x - width, "start" => label.x }.fetch(label.anchor)
      { left: left, right: left + width, top: label.y - 12, bottom: label.y + 4 }
    end

    def overlap?(one, other)
      one[:left] < other[:right] && other[:left] < one[:right] && one[:top] < other[:bottom] && other[:top] < one[:bottom]
    end

    def highest_ground(profile, label)
      0.step(288, 0.5).map { profile.point_at(it) }.select { |x, _| x.between?(label[:left], label[:right]) }.map(&:last).min || User::Journey::Profile::HEIGHT
    end
end
