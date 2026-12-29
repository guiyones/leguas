require "test_helper"

class WorldTest < ActiveSupport::TestCase
  setup { @world = test_world }

  test "carrega as regiões na ordem dos arquivos" do
    assert_equal %w[ alpha beta ], @world.regions.map(&:key)
    assert_equal [ 1, 2 ], @world.regions.map(&:number)
  end

  test "acumula os km pelo mundo" do
    assert_equal [ 0, 10 ], [ @world.phase("a1").start_km, @world.phase("a1").end_km ]
    assert_equal [ 60, 100 ], [ @world.phase("b2").start_km, @world.phase("b2").end_km ]
    assert_equal 30, @world.region("beta").start_km
    assert_equal 100, @world.total_km
    assert_kind_of BigDecimal, @world.total_km
  end

  test "marco sabe sua posição no mundo" do
    assert_equal 15, @world.landmark("a2_mark").world_km
  end

  test "raridade define xp" do
    assert_equal 100, @world.phase("a1").xp
    assert_equal 250, @world.phase("a2").xp
    assert @world.phase("b2").legendary?
  end

  test "milestones em ordem de caminho: marco, chefe, fim de fase, fim de região" do
    expected = [
      [ "landmark:a1_mark", 4, 25 ], [ "phase:a1", 10, 100 ],
      [ "landmark:a2_mark", 15, 25 ], [ "boss:a2", 30, 0 ], [ "phase:a2", 30, 250 ], [ "region:alpha", 30, 500 ],
      [ "boss:b1", 60, 0 ], [ "phase:b1", 60, 250 ], [ "landmark:b2_mark", 70, 25 ],
      [ "boss:b2", 100, 0 ], [ "phase:b2", 100, 250 ], [ "region:beta", 100, 500 ]
    ]

    assert_equal expected, @world.milestones.map { [ it.key, it.at_km, it.xp ] }
  end

  test "região conhece a próxima" do
    assert_equal @world.region("beta"), @world.region("alpha").next
    assert_nil @world.region("beta").next
  end

  test "região reúne os marcos das fases, na ordem" do
    assert_equal %w[ a1_mark a2_mark ], @world.region("alpha").landmarks.map(&:key)
    assert_equal %w[ b2_mark ], @world.region("beta").landmarks.map(&:key)
  end

  test "a partida da região é opcional" do
    assert_equal "Partida Alfa", @world.region("alpha").start_name
    assert_nil @world.region("beta").start_name
  end

  test "a história da partida é opcional" do
    assert_equal "História da partida.", @world.region("alpha").start_story
    assert_nil @world.region("beta").start_story
  end

  test "onde dormir, apoio e altitude do marco são opcionais" do
    with_tips, without_tips = @world.landmark("b2_mark"), @world.landmark("a1_mark")

    assert_equal [ "Pousada B2", "Bar B2", "900 m" ], [ with_tips.sleep, with_tips.support, with_tips.altitude ]
    assert_equal [ nil, nil, nil ], [ without_tips.sleep, without_tips.support, without_tips.altitude ]
  end

  test "a pousada indicada é opcional" do
    data = beta_data
    data["phases"].second["landmarks"].first["recommended"] = "Pousada indicada"

    assert_equal "Pousada indicada", World.new([ alpha_data, data ]).landmark("b2_mark").recommended
    assert_nil @world.landmark("b2_mark").recommended
  end

  test "região sem semanas é viagem: um dia por fase" do
    assert_not @world.region("alpha").trip?
    assert_nil @world.phase("a2").trip_day

    assert @world.region("beta").trip?
    assert_equal Date.new(2030, 2, 4), @world.phase("b1").trip_day
    assert_equal Date.new(2030, 2, 5), @world.phase("b2").trip_day
  end

  test "semanas do mundo, na ordem das fases" do
    assert_equal @world.region("alpha").weeks, @world.weeks
    assert_equal [ 1, 2, 3, 4 ], @world.weeks.map(&:region_number)
  end

  test "a viagem do mundo é a região sem semanas, quando há" do
    assert_equal @world.region("beta"), @world.trip
    assert_nil World.new([ world_data("01_alpha") ]).trip
  end

  test "marco fora da fase é inválido" do
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "01.yml"), <<~YAML)
        key: x
        name: X
        inspired_by: x
        trophy_name: X
        starts_on: 2030-01-07
        phases:
          - { key: x1, name: X1, inspired_by: x, km: 10, symbol: x,
              landmarks: [ { key: m, name: M, at_km: 10.5, story: s } ] }
      YAML

      assert_raises(World::Invalid) { World.load(dir) }
    end
  end

  test "marco no fim da fase é válido: é onde o chefe espera" do
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "01.yml"), <<~YAML)
        key: x
        name: X
        inspired_by: x
        trophy_name: X
        starts_on: 2030-01-07
        phases:
          - { key: x1, name: X1, inspired_by: x, km: 10, symbol: x,
              landmarks: [ { key: m, name: M, at_km: 10, story: s } ] }
      YAML

      assert_equal 10, World.load(dir).landmark("m").at_km
    end
  end

  test "cidade com a chave da partida é inválida: ela nunca abriria no Caminho" do
    data = alpha_data
    data["phases"].second["landmarks"].first["key"] = "start"

    error = assert_raises(World::Invalid) { World.new([ data, beta_data ]) }
    assert_match "chaves repetidas no mundo: start", error.message
  end

  test "chave repetida é inválida" do
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "01.yml"), <<~YAML)
        key: x
        name: X
        inspired_by: x
        trophy_name: X
        starts_on: 2030-01-07
        phases:
          - { key: dup, name: A, inspired_by: x, km: 10, symbol: x }
          - { key: dup, name: B, inspired_by: x, km: 10, symbol: x }
      YAML

      assert_raises(World::Invalid) { World.load(dir) }
    end
  end

  test "raridade desconhecida é inválida" do
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "01.yml"), <<~YAML)
        key: x
        name: X
        inspired_by: x
        trophy_name: X
        starts_on: 2030-01-07
        phases:
          - { key: x1, name: A, inspired_by: x, km: 10, symbol: x, rarity: épica }
      YAML

      assert_raises(World::Invalid) { World.load(dir) }
    end
  end

  test "semanas numeradas dentro da fase, com alívio e lembrete vindos do YAML" do
    weeks = @world.phase("a2").weeks

    assert_equal [ 1, 2, 3, 4 ], weeks.map(&:number)
    assert_equal [ false, false, false, true ], weeks.map(&:light?)
    assert_equal [ nil, "Lembrete 2", nil, nil ], weeks.map(&:note)
    assert_equal "Curtas 1", weeks.first.short_walks
    assert_empty @world.phase("a1").weeks
  end

  test "fase com chefe e dados extras" do
    phase = @world.phase("a2")

    assert phase.boss?
    assert_equal "Chefe A2", phase.boss.name
    assert_equal phase, phase.boss.phase
    assert_not @world.phase("a1").boss?
    assert_nil @world.phase("a1").boss
    assert_equal [ "Foco A2", "Insígnia A2" ], [ phase.focus, phase.insignia_name ]
    assert_equal "Bônus A2", phase.bonus["name"]
    assert phase.rare?
    assert_not @world.phase("a1").rare?
  end

  test "chefe com tipo desconhecido é inválido" do
    assert_raises(World::Invalid) { load_phase("boss: { name: B, description: x, kind: voar }") }
  end

  test "chefe sem parâmetro obrigatório é inválido" do
    assert_raises(World::Invalid) { load_phase("boss: { name: B, description: x, kind: distance_with_load, km: 10 }") }
    assert_raises(World::Invalid) { load_phase("boss: { name: B, description: x, kind: climb }") }
    assert_raises(World::Invalid) { load_phase("boss: { name: B, description: x, kind: consecutive_days, days: 1, km: 10, load_kg: 5 }") }
  end

  test "região tem começo, escala e semanas numeradas na região" do
    region = @world.region("alpha")

    assert_equal Date.new(2030, 1, 7), region.starts_on
    assert_equal 60, region.planned_km
    assert_equal 5, region.map_km(10) # 30 km de mapa / 60 planejados
    assert_equal [ 1, 2, 3, 4 ], region.weeks.map(&:region_number)
    assert_equal Date.new(2030, 2, 3), region.ends_on
  end

  test "conversão entre km reais e km de mapa fecha exata nas pontas" do
    data = alpha_data.merge("planned_km" => 560)
    data["phases"].second["km"] = 174
    region = World.new([ data ]).region("alpha")

    assert_equal 184, region.map_km(560)
    assert_equal 560, region.real_km(184)
    assert_equal 7, @world.region("beta").map_km(7)
    assert_equal 7, @world.region("beta").real_km(7)
  end

  test "região sem km planejado anda em escala 1, e a última não tem fim" do
    region = @world.region("beta")

    assert_nil region.planned_km
    assert_equal 10, region.map_km(10)
    assert_empty region.weeks
    assert_nil region.ends_on
  end

  test "numeração na região continua de uma fase para a outra" do
    data = alpha_data
    data["phases"].first["weeks"] = [ {}, {} ]
    data["phases"].second["boss"]["week"] = 5
    region = World.new([ data ]).region("alpha")

    assert_equal [ 1, 2, 3, 4, 5, 6 ], region.weeks.map(&:region_number)
    assert_equal [ 1, 2, 1, 2, 3, 4 ], region.weeks.map(&:number)
    assert_equal Date.new(2030, 1, 21), region.weeks.third.starts_on
    assert_equal [ 5 ], region.weeks.select(&:boss?).map(&:region_number)
  end

  test "mundo começa com a primeira região" do
    assert_equal Date.new(2030, 1, 7), @world.starts_on
  end

  test "acha a região e a semana de uma data" do
    assert_nil @world.region_on(Date.new(2030, 1, 6))
    assert_equal "alpha", @world.region_on(Date.new(2030, 1, 7)).key
    assert_equal "alpha", @world.region_on(Date.new(2030, 2, 3)).key
    assert_equal "beta", @world.region_on(Date.new(2030, 2, 4)).key
    assert_nil @world.week_on(Date.new(2030, 1, 6))
    assert_equal 3, @world.week_on(Date.new(2030, 1, 23)).region_number
    assert_nil @world.week_on(Date.new(2030, 2, 10)) # beta não tem semanas
  end

  test "segunda de cada semana da região" do
    region = @world.region("alpha")

    assert_equal Date.new(2030, 1, 7), region.week_starts_on(1)
    assert_equal Date.new(2030, 1, 28), region.week_starts_on(4)
  end

  test "starts_on aceita data ou texto" do
    [ "2030-01-07", Date.new(2030, 1, 7) ].each do |starts_on|
      assert_equal Date.new(2030, 1, 7), World.new([ alpha_data.merge("starts_on" => starts_on) ]).starts_on
    end
  end

  test "região com semanas precisa começar na segunda" do
    error = assert_raises(World::Invalid) { World.new([ alpha_data.merge("starts_on" => "2030-01-08") ]) }

    assert_equal "região alpha: starts_on 2030-01-08 não é segunda-feira", error.message
  end

  test "starts_on ilegível ou ausente é inválido" do
    [ "janeiro", nil ].each do |starts_on|
      assert_raises(World::Invalid) { World.new([ alpha_data.merge("starts_on" => starts_on) ]) }
    end
  end

  test "região sem semanas pode começar em qualquer dia" do
    world = World.new([ alpha_data, beta_data.merge("starts_on" => "2030-02-05") ])

    assert_equal Date.new(2030, 2, 5), world.trip.starts_on
    assert_equal Date.new(2030, 2, 5), world.trip.phases.first.trip_day
  end

  test "viagem que começa no meio da última semana encurta a semana" do
    world = World.new([ alpha_data, beta_data.merge("starts_on" => "2030-02-03") ])
    last_week = world.region("alpha").weeks.last

    assert_equal Date.new(2030, 1, 28), last_week.starts_on
    assert_equal Date.new(2030, 2, 2), last_week.ends_on
    assert_equal last_week, world.week_on(Date.new(2030, 2, 2))
    assert_nil world.week_on(Date.new(2030, 2, 3))
    assert_equal "beta", world.region_on(Date.new(2030, 2, 3)).key
  end

  test "regiões fora de ordem no calendário são inválidas" do
    [ "2029-12-31", "2030-01-07" ].each do |starts_on|
      assert_raises(World::Invalid) { World.new([ alpha_data, beta_data.merge("starts_on" => starts_on) ]) }
    end
  end

  test "semanas que passam do começo da próxima região são inválidas, dizendo a região" do
    data = alpha_data
    assert_equal 4, World.new([ data, beta_data ]).region("alpha").weeks.size   # até a véspera da Beta

    data["phases"].second["weeks"] << {}
    error = assert_raises(World::Invalid) { World.new([ data, beta_data ]) }
    assert_equal "região alpha: a semana 5 começa em 2030-02-04, depois do fim dela, em 2030-02-03", error.message

    assert_equal 5, World.new([ data ]).region("alpha").weeks.size   # a última região não tem fim
  end

  test "planned_km zero ou negativo é inválido, dizendo a região" do
    [ 0, -5 ].each do |planned_km|
      error = assert_raises(World::Invalid) { World.new([ alpha_data.merge("planned_km" => planned_km) ]) }

      assert_equal "região alpha: planned_km precisa ser maior que zero, veio #{planned_km}", error.message
    end
  end

  test "chefe de fase com semanas exige week válida" do
    [ nil, 0, 5, "3" ].each do |week|
      data = alpha_data
      data["phases"].second["boss"]["week"] = week
      assert_raises(World::Invalid, "week: #{week.inspect}") { World.new([ data ]) }
    end
  end

  test "chefe só aceita semana da própria fase, não de outra da região" do
    data = alpha_data
    data["phases"].first["weeks"] = [ {}, {} ]   # semanas 1 e 2 da região; a fase A2 fica com 3 a 6

    [ 2, 7, 3.0 ].each do |week|
      data["phases"].second["boss"]["week"] = week
      assert_raises(World::Invalid, "week: #{week}") { World.new([ data ]) }
    end

    [ 3, 6 ].each do |week|
      data["phases"].second["boss"]["week"] = week
      assert_equal week, World.new([ data ]).phase("a2").boss.week
    end
  end

  test "chefe de fase sem semanas não aceita semana" do
    data = beta_data
    data["phases"].first["boss"]["week"] = 1
    assert_raises(World::Invalid) { World.new([ data ]) }
  end

  test "achievement boss aponta para a fase" do
    assert_equal @world.phase("a2"), Achievement.find("boss:a2", world: @world).subject
  end

  private
    def alpha_data = world_data("01_alpha")
    def beta_data = world_data("02_beta")

    def load_phase(extra)
      Dir.mktmpdir do |dir|
        File.write(File.join(dir, "01.yml"), <<~YAML)
          key: x
          name: X
          inspired_by: x
          trophy_name: X
          starts_on: 2030-01-07
          phases:
            - { key: x1, name: A, inspired_by: x, km: 8, symbol: x, #{extra} }
        YAML

        World.load(dir)
      end
    end
end
