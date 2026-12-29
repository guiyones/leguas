require "test_helper"

class WorldContentTest < ActiveSupport::TestCase
  include ArtHelper

  setup do
    @world = World.load(World::ROOT)
    @training = @world.region("rumo_a_consolacao")
    @trip = @world.region("o_caminho")
  end

  test "só o treino e a viagem entram no jogo; standby fica de fora" do
    assert_equal %w[ rumo_a_consolacao o_caminho ], @world.regions.map(&:key)
    assert World::ROOT.join("standby/04_vento_austral.yml").exist?
  end

  test "região 1 tem 17 semanas de 4/1 a 1/5/2027, véspera da largada" do
    assert_equal 17, @training.weeks.size
    assert_equal Date.new(2027, 1, 4), @training.weeks.first.starts_on
    assert_equal Date.new(2027, 5, 1), @training.weeks.last.ends_on
    assert_equal [ 4, 4, 4, 5 ], @training.phases.map { it.weeks.size }
  end

  test "o treino parte de Águas da Prata, e a viagem de onde o treino termina" do
    assert_equal "Águas da Prata", @training.start_name
    assert_nil @trip.start_name
    assert_equal "consolacao", @training.landmarks.last.key
  end

  test "a viagem tem um dia por fase, de 2 a 7/5" do
    assert_equal (Date.new(2027, 5, 2)..Date.new(2027, 5, 7)).to_a, @trip.phases.map(&:trip_day)
  end

  test "longas do plano" do
    assert_equal [ 10, 11, 12, 10, 13, 14.5, 16, 12, 17.5, 19, 21, 15, 23, 25, 28, 15, 10 ],
      @training.weeks.map { challenge(it, :long_walk).km }
  end

  test "dia seguinte só nas semanas de fim de semana duplo" do
    next_days = @training.weeks.select { challenge(it, :next_day_walk) }.to_h { [ it.region_number, challenge(it, :next_day_walk).km ] }

    assert_equal({ 6 => 6, 7 => 8, 9 => 10, 10 => 10, 11 => 12, 13 => 15, 14 => 18, 15 => 20 }, next_days)
  end

  test "caminhadas da semana e minutos" do
    walks = @training.weeks.map { challenge(it, :walks) }

    assert_equal [ 2, 2, 2, 2, 3, 3, 3, 2, 3, 3, 3, 2, 3, 3, 2, 2, 2 ], walks.map(&:count)
    assert_equal [ 45 ] * 16 + [ 30 ], walks.map(&:min_minutes)
  end

  test "mochila e caminhadas por escrito em toda semana" do
    assert_equal [ "2–3 kg", "3 kg", "3–4 kg", "3–4 kg", "4–5 kg", "4–5 kg", "5 kg", "5 kg", "5–6 kg", "6 kg", "6–7 kg", "6–7 kg",
      "peso real", "peso real", "kit completo", "peso real", "metade do peso" ], @training.weeks.map(&:load)

    @training.weeks.each do |week|
      walks = challenge(week, :walks)
      assert_equal "#{walks.count} de #{walks.min_minutes} min", week.short_walks
    end
  end

  test "longa no sábado, menos na semana 17, que é na segunda" do
    assert_equal Date.new(2027, 4, 26), @training.weeks.last.long_walk_on
    assert @training.weeks[0..-2].all? { it.long_walk_on.saturday? }
  end

  test "semanas de alívio" do
    assert_equal [ 4, 8, 12, 16, 17 ], @training.weeks.select(&:light?).map(&:region_number)
  end

  test "lembrete curto em toda semana, sem força" do
    @training.weeks.each do |week|
      assert week.note.present?, "semana #{week.region_number} sem lembrete"
      assert_operator week.note.length, :<=, 140
      assert_no_match(/força/i, week.note)
    end
  end

  test "a descida semanal aparece nos lembretes das semanas 5 a 7 e 11" do
    notes = @training.weeks.map(&:note)

    assert_equal [ 5, 6, 7, 11 ], notes.each_index.select { notes[it].match?(/descida/i) }.map(&:next)
  end

  test "mapa da região 1 tem 161 km e fases em 30, 72, 120 e 161" do
    assert_equal 161, @training.km
    assert_equal [ 30, 72, 120, 161 ], @training.phases.map(&:end_km)
    assert_equal 520, @training.planned_km
  end

  test "quem cumpre o plano a 5 km/h chega a Consolação" do
    plan_km = @training.weeks.sum do |week|
      walks = challenge(week, :walks)
      long_km, next_day_km = %i[ long_walk next_day_walk ].map { challenge(week, it)&.km || 0 }

      long_km + next_day_km + walks.count * walks.min_minutes / 60.0 * 5
    end

    assert_operator plan_km, :>=, @training.planned_km
  end

  test "marcos da região 1 na ordem do ramal" do
    expected = { "andradas" => 30, "serra_dos_lima" => 46, "barra" => 52, "crisolia" => 66, "ouro_fino" => 72,
      "inconfidentes" => 82, "borda_da_mata" => 102, "tocos_do_moji" => 120, "estiva" => 142, "consolacao" => 161 }

    assert_equal expected, @training.landmarks.to_h { [ it.key, it.world_km ] }
  end

  test "um ensaio de uma caminhada só nas semanas 3, 7, 11 e 15" do
    bosses = @training.phases.map(&:boss)

    assert_equal [ 3, 7, 11, 15 ], bosses.map(&:week)
    assert_equal %w[ distance ] * 4, bosses.map(&:kind)
    assert_equal [ 12, 16, 21, 28 ], bosses.map(&:km)
    assert_equal [ 12, 16, 21, 28 ].map { "Ensaio de #{it} km" }, bosses.map(&:name)
    assert_equal [ 12, 16, 21, 28 ].map { "#{it} km numa caminhada." }, bosses.map(&:description)
  end

  test "na semana de ensaio, o ensaio é a longa do plano" do
    @training.phases.map(&:boss).each do |boss|
      assert_equal challenge(@training.weeks[boss.week - 1], :long_walk).km, boss.km, "semana #{boss.week}"
    end
  end

  test "seguindo o plano à risca, a longa sugerida é a do plano nas 17 semanas" do
    user = users(:viajante)
    @training.weeks.each do |week|
      walk_on user, challenge(week, :long_walk).km, on: week.long_walk_on
      if next_day = challenge(week, :next_day_walk)
        walk_on user, next_day.km, on: week.long_walk_on + 1
      end
    end
    log = user.reload.training_log

    capped = @training.weeks.select { User::LongWalkSuggestion.new(it, log: log).capped? }

    assert_empty capped.map(&:region_number)
  end

  test "região 2 começa em 2/5/2027 com 6 fases somando 127 km" do
    assert_equal Date.new(2027, 5, 2), @trip.starts_on
    assert_equal [ 21, 24, 20, 14, 28, 20 ], @trip.phases.map(&:km)
    assert_equal 127, @trip.km
    assert_equal 10, @trip.map_km(10)
    assert_empty @trip.weeks
    assert @trip.phases.none?(&:boss?)
  end

  test "cada dia da viagem termina no marco da cidade de chegada" do
    assert_equal %w[ paraisopolis luminosa campista campos_do_jordao pedrinhas aparecida ], @trip.phases.map { it.landmarks.sole.key }
    @trip.phases.each { assert_equal it.km, it.landmarks.sole.at_km }
  end

  test "nenhum chefe exige peso de mochila" do
    assert @training.phases.map(&:boss).none? { it.load_kg&.positive? }
  end

  test "nenhum desafio nem chefe de escada" do
    assert_empty @training.weeks.flat_map(&:challenges).map(&:kind) - %i[ long_walk next_day_walk walks ]
    assert_empty @training.phases.map { it.boss.kind } & %w[ climb climb_with_load ]
  end

  test "toda fase tem insígnia nomeada e foco, toda região tem troféu nomeado" do
    @world.phases.each do |phase|
      assert phase.insignia_name.present?, "#{phase.key} sem nome de insígnia"
      assert phase.focus.present?, "#{phase.key} sem foco"
    end
    assert @world.regions.all? { it.trophy_name.present? }
  end

  test "o mundo inteiro pode ser vencido, chefe por chefe" do
    travel_whole_world users(:viajante), world: @world
    journey = User::Journey.new(users(:viajante), world: @world)

    assert journey.finished?
    assert_equal @world.total_km, journey.position_km
  end

  test "caminhada de antes de 4/1 fica no histórico e não move o jogo" do
    travel_to Date.new(2026, 12, 28).noon
    walk = walk_on users(:viajante), 0, 5
    journey = User::Journey.new(users(:viajante), world: @world)

    assert_includes users(:viajante).training_log.entries_newest_first, walk
    assert_equal 0, journey.xp
    assert_equal 0, journey.position_km
  end

  test "toda chave de fase, chefe e marco tem arte" do
    @world.phases.each do |phase|
      assert_svg :insignias, phase.key
      assert_svg :bosses, phase.key if phase.boss?
    end
    @world.landmarks.each { assert_svg :stamps, it.key }
    @world.phases.select(&:boss?).each { assert_svg :rehearsals, it.key }
  end

  test "não há dois carimbos nem duas insígnias de ensaio iguais" do
    arts = @world.landmarks.map { art_path_for(:stamps, it.key).read } + @world.phases.select(&:boss?).map { art_path_for(:rehearsals, it.key).read }

    assert_equal 20, arts.size
    assert_empty arts.tally.select { |_, count| count > 1 }
  end

  test "as insígnias dos ensaios" do
    assert_equal [ "Divisa de Minas", "Bota Amaciada", "Fôlego de Serra", "Ensaio Cumprido" ], @training.phases.map(&:insignia_name)
  end

  test "todo marco tem história curta, sem travessão" do
    @world.landmarks.each { assert_short_text it.story, "história de #{it.key}", max: 280 }
  end

  test "as histórias servem antes, na chegada e depois: não contam o que o viajante já fez" do
    @world.landmarks.each { assert_no_match(/você (já está|entrou|voltou|venceu|desceu)/, it.story, it.key) }
  end

  test "distância entre cidades nas histórias é km de mapa" do
    { "andradas" => 30, "barra" => 14, "crisolia" => 6, "borda_da_mata" => 59 }.each do |key, km|
      assert_match(/\b#{km} km de mapa/, @world.landmark(key).story)
    end
  end

  test "as histórias dizem só o que a fonte diz" do
    assert_match(/fábrica de polvilho/, @world.landmark("consolacao").story)
    assert_match(/Em 1909, o povoado virou uma colônia agrícola/, @world.landmark("inconfidentes").story)
    assert_no_match(/daí o nome/, @world.landmark("borda_da_mata").story)
  end

  test "Águas da Prata tem história; a viagem parte de Consolação, que já tem a dela" do
    assert_short_text @training.start_story, "história da partida", max: 280
    assert_nil @trip.start_story
  end

  test "toda parada da viagem diz onde dormir, o apoio do dia e o relevo" do
    @trip.landmarks.each do |landmark|
      %i[ sleep support altitude ].each { assert_short_text landmark.public_send(it), "#{it} de #{landmark.key}", max: 200 }
      assert_match(/em nov\/2026/, landmark.sleep, "#{landmark.key}: preço sem data")
    end
  end

  test "os gargalos pedem reserva cedo" do
    early = @trip.landmarks.select { it.sleep.match?(/reserve o quanto antes/i) }

    assert_equal %w[ luminosa campista aparecida ], early.map(&:key)
  end

  test "a descida para Pedrinhas começa no Horto, de circular" do
    assert_match(/circular até o Horto/, @world.landmark("pedrinhas").support)
  end

  test "as dicas dizem as distâncias da Planilha 21" do
    assert_match(/Dona Inês \(4 km adiante\)/, @world.landmark("luminosa").sleep)
    assert_match(/quase 16 km sem nada/, @world.landmark("pedrinhas").support)
  end

  test "no treino, só Consolação tem dica: onde dormir na véspera da largada" do
    consolacao, *others = @training.landmarks.reverse

    assert_short_text consolacao.sleep, "sleep de consolacao", max: 200
    assert_match(%r{\ANoite de sábado, 1/5: Pousada Dona Elza .+em dez/2026}, consolacao.sleep)
    assert_equal [ nil, nil ], [ consolacao.support, consolacao.altitude ]
    others.each { assert_equal [ nil, nil, nil ], [ it.sleep, it.support, it.altitude ], it.key }
  end

  test "a credencial se tira em Consolação, de onde a viagem sai" do
    assert_match(%r{credencial.+Santo Sabor.+2/5}, @world.landmark("consolacao").story)
    @trip.landmarks.each { assert_no_match(/credencial/, [ it.story, it.recommended, it.sleep ].join(" "), it.key) }
  end

  test "Paraisópolis traz as pousadas e o relevo do primeiro dia" do
    paraisopolis = @world.landmark("paraisopolis")

    assert_match(/Pousada da Praça.+Pousada da Fé/, paraisopolis.sleep)
    assert_match(/490 m de subida e 570 m de descida/, paraisopolis.altitude)
  end

  test "no domingo da largada a caminhada já é da viagem, não da semana 17" do
    travel_to Date.new(2027, 5, 2).noon
    walk_on users(:viajante), 21, on: Date.current
    journey = User::Journey.new(users(:viajante), world: @world)

    assert_nil journey.current_week
    assert_equal 21, journey.walked_km(@trip)
    assert_equal 0, journey.walked_km(@training)
    assert journey.landmark_reached?(@world.landmark("paraisopolis"))
  end

  test "quatro cidades trazem a pousada indicada por quem fez o caminho, com preço datado" do
    names = { "paraisopolis" => "Verissimu's", "luminosa" => "Panorâmica", "campos_do_jordao" => "Refúgio dos Peregrinos", "pedrinhas" => "Dona Palmira" }

    assert_equal names.keys, @world.landmarks.select(&:recommended).map(&:key)
    names.each do |key, name|
      landmark = @world.landmark(key)

      assert_short_text landmark.recommended, "recommended de #{key}", max: 200
      assert_match(/#{name}.*em nov\/2026/, landmark.recommended)
      assert_no_match(/#{name}/, landmark.sleep, "#{key}: a indicada não se repete nas outras opções")
    end
  end

  test "a Panorâmica avisa que muda os dias" do
    assert_match(/9 km adiante.*segunda a uns 33 km, com parte da subida, e deixa a terça com uns 13/, @world.landmark("luminosa").recommended)
  end

  test "na Dona Palmira, o jantar e o café são para perguntar" do
    assert_match(/pergunte se há jantar e se o café está incluído/, @world.landmark("pedrinhas").recommended)
  end

  test "avatar em svg" do
    %w[ portrait traveler ].each { assert_svg :avatar, it }
  end

  private
    def challenge(week, kind) = week.challenges.find { it.kind == kind }

    def assert_short_text(text, label, max:)
      assert text.present?, "falta #{label}"
      assert_operator text.length, :<=, max, label
      assert_no_match(/—/, text, label)
    end

    def assert_svg(kind, key)
      path = art_path_for(kind, key)
      assert path.exist?, "falta art/#{kind}/#{key}.svg"

      svg = path.read
      assert svg.start_with?("<svg"), "art/#{kind}/#{key}.svg não começa com <svg"
      assert_includes svg, "viewBox", "art/#{kind}/#{key}.svg sem viewBox"
    end
end
