require "test_helper"

# Mundo de teste: Alfa de 7/1 a 3/2/2030, 60 km reais para 30 de mapa, 4 semanas (todas
# da fase A2), chefe A2 em 21/1. Beta a partir de 4/2, escala 1, sem semanas.
class User::JourneyTest < ActiveSupport::TestCase
  setup do
    @user = users(:viajante)   # meta diária 3 km, 50 degraus
    @world = test_world
    @alpha, @beta = @world.regions
  end

  test "antes do começo: nada conta e a semana 1 espera" do
    on "2030-01-01"
    walk "2029-12-31", 9
    climb "2029-12-31", 12

    assert_equal 0, journey.total_km
    assert_equal 0, journey.climbed_m
    assert_equal 0, journey.position_km
    assert_equal 0, journey.xp
    assert_empty journey.dates
    assert_empty journey.achievement_keys
    assert_equal 1, journey.current_week.region_number
    assert_equal "a2", journey.current_phase.key
    assert_equal "alpha", journey.current_region.key
    assert_equal :current, journey.region_status(@alpha)
    assert_equal :locked, journey.region_status(@beta)
    assert_not journey.started?
  end

  test "caminhadas de antes do começo continuam fora depois que o jogo começa" do
    on "2030-01-08"
    walk "2030-01-06", 9
    walk "2030-01-07", 4

    assert journey.started?
    assert_equal 4, journey.total_km
    assert_equal 2, journey.position_km
    assert_equal [ Date.new(2030, 1, 7) ], journey.dates
    assert_equal 40 + 30 + Mission::XP, journey.xp   # km, longa da semana 1 e o bônus do dia 7
  end

  test "começou, sem caminhadas: o viajante está no início" do
    on "2030-01-07"

    assert journey.started?
    assert_equal 0, journey.position_km
    assert_equal 0, journey.phase_progress
    assert_equal "landmark:a1_mark", journey.next_milestone.key
    assert_equal 8, journey.km_to_next               # 4 km no mapa, 8 de verdade
    assert_equal :hidden, journey.boss_status(phase("a2"))
  end

  test "km move o viajante em escala" do
    on "2030-01-10"
    walk "2030-01-07", 5
    walk "2030-01-09", 7

    assert_equal 12, journey.total_km
    assert_equal 6, journey.position_km
    assert_equal 6, journey.progress_km(@alpha)
    assert_equal 0, journey.progress_km(@beta)
    assert_equal "landmark:a2_mark", journey.next_milestone.key
    assert_equal 18, journey.km_to_next              # 9 km no mapa
  end

  test "completar os km planejados chega exatamente no fim, mesmo com escala em dízima" do
    data = YAML.load_file(Rails.root.join("test/world/01_alpha.yml"), permitted_classes: [ Date ])
    data["planned_km"] = 560
    data["phases"].second["km"] = 174                # 184 km de mapa
    @world = World.new([ data ])
    on "2030-02-03"
    28.times { |day| walk Date.new(2030, 1, 7) + day, 20 }

    assert_equal 560, journey.total_km
    assert_equal 184, journey.position_km
  end

  test "posição para no fim da região e salta quando a próxima começa" do
    on "2030-01-16"
    8.times { |day| walk Date.new(2030, 1, 7) + day, 10 }

    assert_equal 80, journey.total_km
    assert_equal 30, journey.position_km

    @user.walks.destroy_all
    walk "2030-01-08", 10
    on "2030-02-03"
    assert_equal 5, journey.position_km

    on "2030-02-04"
    assert_equal 30, journey.position_km
    assert_equal 5, journey.progress_km(@alpha)
    assert_equal "beta", journey.current_region.key
  end

  test "só as caminhadas da segunda região movem o viajante nela" do
    on "2030-02-06"
    walk "2030-02-03", 80
    walk "2030-02-04", 7

    assert_equal 37, journey.position_km
    assert_equal 7, journey.progress_km(@beta)
    assert_equal 33, journey.km_to_next              # Marco B2, no km 70
  end

  test "marco pulado pelo salto fica sem carimbo" do
    on "2030-02-05"
    walk "2030-01-08", 20                            # km 10 no mapa; o Marco A2 fica no 15

    keys = journey.reached_milestones.map(&:key)
    assert_includes keys, "landmark:a1_mark"
    assert_includes keys, "phase:a1"
    assert_not_includes keys, "landmark:a2_mark"
    assert_not journey.landmark_reached?(@world.landmark("a2_mark"))
    assert_equal "landmark:b2_mark", journey.next_milestone.key
  end

  test "fase sem chefe é vencida pelo km no mapa" do
    on "2030-01-09"
    walk "2030-01-07", 19
    assert_not journey.phase_completed?(phase("a1"))

    walk "2030-01-08", 1
    assert journey.phase_completed?(phase("a1"))
    assert_equal :defeated, journey.boss_status(phase("a1"))
    assert_equal 0, journey.km_in_phase              # a fase de hoje é a A2, que começa no km 10
  end

  test "chefe aparece na segunda da semana dele, não pelo km" do
    walk "2030-01-08", 60
    on "2030-01-20"
    assert_nil journey.boss_appeared_on(phase("a2"))
    assert_equal :hidden, journey.boss_status(phase("a2"))
    assert_equal :current, journey.phase_status(phase("a2"))
    assert_not_includes journey.achievement_keys, "boss:a2"

    on "2030-01-21"
    assert_equal Date.new(2030, 1, 21), journey.boss_appeared_on(phase("a2"))
    assert_equal :waiting, journey.boss_status(phase("a2"))
    assert_equal :boss, journey.phase_status(phase("a2"))
    assert_includes journey.achievement_keys, "boss:a2"
    assert_not_includes journey.achievement_keys, "phase:a2"
  end

  test "chefe perdido não segura o viajante nem os outros" do
    on "2030-02-08"
    walk "2030-02-05", 5, load_kg: 5
    walk "2030-02-06", 5, load_kg: 5                 # dois dias, 10 km: derruba B2

    assert_equal :waiting, journey.boss_status(phase("a2"))
    assert_equal :waiting, journey.boss_status(phase("b1"))
    assert_equal :defeated, journey.boss_status(phase("b2"))
    assert_equal 40, journey.position_km
    assert_equal :boss, journey.phase_status(phase("a2"))
  end

  test "o mesmo dia pode derrubar mais de um chefe" do
    on "2030-02-08"
    walk "2030-02-07", 12
    climb "2030-02-07", 12                           # 12 × 50 × 0,17 = 102 m

    assert_equal Date.new(2030, 2, 7), journey.boss_defeated_on(phase("a2"))
    assert_equal Date.new(2030, 2, 7), journey.boss_defeated_on(phase("b1"))
  end

  test "chefe cai depois da semana dele" do
    on "2030-02-01"
    walk "2030-01-30", 12
    walk "2030-01-31", 12

    assert_equal Date.new(2030, 1, 30), journey.boss_defeated_on(phase("a2"))
    assert_equal :defeated, journey.boss_status(phase("a2"))
    assert journey.phase_completed?(phase("a2"))
  end

  test "chefe cai no próprio dia em que aparece" do
    on "2030-01-21"
    walk "2030-01-21", 12

    assert_equal Date.new(2030, 1, 21), journey.boss_defeated_on(phase("a2"))
  end

  test "feito antes de o chefe aparecer não derruba" do
    walk "2030-01-15", 12

    on "2030-01-20"
    assert_equal :hidden, journey.boss_status(phase("a2"))

    on "2030-01-21"
    assert_equal :waiting, journey.boss_status(phase("a2"))
    assert_nil journey.boss_defeated_on(phase("a2"))
  end

  test "excluir a caminhada do feito faz o chefe voltar a esperar" do
    on "2030-01-25"
    feat = walk "2030-01-24", 12
    assert_equal :defeated, journey.boss_status(phase("a2"))

    feat.destroy
    assert_equal :waiting, journey.boss_status(phase("a2"))
  end

  test "mudar os degraus do perfil derruba ou devolve um chefe de escada" do
    on "2030-02-06"
    climb "2030-02-05", 12                           # 102 m
    assert_equal :defeated, journey.boss_status(phase("b1"))

    @user.update!(stair_steps: 40)                   # 81,6 m
    assert_equal :waiting, journey.boss_status(phase("b1"))

    @user.update!(stair_steps: 50)
    assert_equal :defeated, journey.boss_status(phase("b1"))
  end

  test "fase atual é a do calendário" do
    on "2030-01-23"
    assert_equal "a2", journey.current_phase.key

    walk "2030-01-22", 12
    assert journey.phase_completed?(phase("a2"))
    assert_equal "a2", journey.current_phase.key
    assert_equal 3, journey.current_week.region_number
  end

  test "sem semana, a fase atual é a primeira não concluída da região" do
    on "2030-02-06"
    assert_equal "b1", journey.current_phase.key

    climb "2030-02-05", 12
    assert_equal "b2", journey.current_phase.key

    walk "2030-02-05", 5, load_kg: 5
    walk "2030-02-06", 5, load_kg: 5
    assert_equal "b2", journey.current_phase.key     # todas concluídas: fica na última
  end

  test "região só de fases sem chefe e sem semanas avança por km" do
    @world = world_of_plain_phases(24, 20, 14)
    on "2030-01-10"
    assert_equal "p1", journey.current_phase.key
    assert_nil journey.current_week
    assert_equal [ "landmark:p1_end", 24 ], [ journey.next_milestone.key, journey.km_to_next ]

    walk "2030-01-07", 23
    assert_equal "p1", journey.current_phase.key
    assert_equal 23, journey.km_in_phase

    walk "2030-01-08", 6
    assert_equal 29, journey.position_km
    assert_equal "p2", journey.current_phase.key
    assert_equal 5, journey.km_in_phase
    assert_equal [ "landmark:p2_end", 15 ], [ journey.next_milestone.key, journey.km_to_next ]
    assert_equal %i[ completed current upcoming ], @world.phases.map { journey.phase_status(it) }
    assert_equal %w[ landmark:p1_end phase:p1 ], journey.reached_milestones.map(&:key)

    walk "2030-01-09", 40
    assert journey.finished?
    assert_equal 58, journey.position_km
    assert_equal "p3", journey.current_phase.key
    assert_nil journey.next_milestone
    assert_nil journey.km_to_next
  end

  test "depois da última semana current_week é nil" do
    on "2030-02-10"

    assert_nil journey.current_week
    assert_equal "beta", journey.current_region.key
  end

  test "caminhada cai na semana da data dela" do
    on "2030-01-20"
    walk "2030-01-10", 3                             # a longa da semana 1
    walk "2030-01-13", 2, minutes: 40                # domingo da semana 1
    walk "2030-01-14", 2, minutes: 40                # segunda da semana 2
    walk "2030-01-16", 3                             # a longa da semana 2
    walk "2030-01-20", 2, minutes: 45
    week1, week2, week3 = @alpha.weeks

    assert_equal [ 1, 2, 0 ], [ week1, week2, week3 ].map { |week| done(week, :walks) }
  end

  test "longa, dia seguinte e escada contam na semana da data" do
    on "2030-01-20"
    walk "2030-01-15", 3
    walk "2030-01-16", 2
    climb "2030-01-15", 2
    week2 = @alpha.weeks.second

    assert_equal [ 1, 1, 1 ], %i[ long_walk next_day_walk stairs ].map { |kind| done(week2, kind) }
  end

  test "semana completa é conquistada na hora, dá xp e entra nas conquistas" do
    on "2030-01-09"
    walk "2030-01-07", 2, minutes: 40
    walk "2030-01-08", 2, minutes: 40
    assert_empty journey.completed_weeks

    walk "2030-01-09", 3
    week1 = @alpha.weeks.first

    assert_equal [ week1 ], journey.completed_weeks
    assert_equal 2 * 15 + 30 + 50, journey.week_progress(week1).xp
    assert_equal 70 + 2 * 15 + 30 + 50 + Mission::XP, journey.xp
    assert_equal "week:a2:1", journey.achievement_keys.last
  end

  test "semana sem nenhum dia tem progresso vazio" do
    on "2030-01-09"
    week = @alpha.weeks.last

    assert_equal [ 0, 0 ], week.challenges.map { journey.week_progress(week).done(it) }
    assert_equal 0, journey.week_progress(week).xp
  end

  test "longa sugerida olha as caminhadas de antes do começo do jogo" do
    @world = world_with_long_walk(20)
    on "2030-01-07"
    walk "2030-01-05", 12
    suggestion = journey.week_progress(@world.regions.first.weeks.first).suggestion

    assert suggestion.capped?
    assert_equal 14, suggestion.km                   # 12 × 1,15 = 13,8
  end

  test "chefe de distância fora do alcance da longa sugerida" do
    @world = world_with(long_walk: 12)
    on "2030-01-22"
    assert_equal 10, journey.long_walk_suggestion.km
    assert journey.boss_out_of_reach?(phase("a2"))

    walk "2030-01-15", 11                            # sugere os 12 do plano, o que o chefe pede
    assert_equal 12, journey.long_walk_suggestion.km
    assert_not journey.boss_out_of_reach?(phase("a2"))
  end

  test "chefe de dois dias compara com a longa mais o dia seguinte" do
    boss = { "name" => "B", "description" => "x", "kind" => "consecutive_days", "days" => 2, "km" => 15, "load_kg" => 0, "week" => 3 }
    on "2030-01-22"

    @world = world_with(long_walk: 10, next_day_walk: 5, boss: boss)
    assert_not journey.boss_out_of_reach?(phase("a2"))

    @world = world_with(long_walk: 10, next_day_walk: 4.5, boss: boss)
    assert journey.boss_out_of_reach?(phase("a2"))

    @world = world_with(long_walk: 10, boss: boss)
    assert journey.boss_out_of_reach?(phase("a2"))
  end

  test "chefes que ficaram para trás: só os que esperam em fases anteriores à atual" do
    on "2030-01-22"
    assert_equal :waiting, journey.boss_status(phase("a2"))
    assert_empty journey.bosses_left_behind          # o da fase atual não conta

    on "2030-02-05"                                  # os dois da Beta já esperam, a fase é a B1
    assert_equal [ phase("a2") ], journey.bosses_left_behind

    walk "2030-02-05", 12                            # derruba o A2
    assert_empty journey.bosses_left_behind
  end

  test "sem aviso com o chefe escondido, derrotado ou sem semana, nem em fase sem chefe" do
    on "2030-01-20"
    assert_not journey.boss_out_of_reach?(phase("a2"))    # escondido
    assert_not journey.boss_out_of_reach?(phase("a1"))    # sem chefe

    on "2030-02-05"
    assert_equal :waiting, journey.boss_status(phase("a2"))
    assert_nil journey.long_walk_suggestion
    assert_not journey.boss_out_of_reach?(phase("a2"))    # sem semana

    on "2030-01-22"
    walk "2030-01-22", 12
    assert_not journey.boss_out_of_reach?(phase("a2"))    # derrotado
  end

  test "sem aviso em semana sem longa e em chefe de outro tipo" do
    on "2030-01-22"

    @world = world_with(long_walk: nil)
    assert_not journey.boss_out_of_reach?(phase("a2"))

    @world = world_with(long_walk: 3, boss: { "name" => "B", "description" => "x", "kind" => "climb", "climb_m" => 500, "week" => 3 })
    assert_equal :waiting, journey.boss_status(phase("a2"))
    assert_not journey.boss_out_of_reach?(phase("a2"))
  end

  test "xp soma km reais, marcos e escada do jogo" do
    on "2030-02-06"
    climb "2030-01-06", 12                           # antes do começo
    climb "2030-02-05", 6                            # 51 m, não derruba o chefe
    walk "2030-02-05", 2

    assert_equal 51, journey.climbed_m
    assert_equal 20 + 10, journey.xp                 # 51 / 5
  end

  test "missões só contam do começo em diante" do
    on "2030-02-06"
    walk "2030-01-06", 5
    walk "2030-02-05", 5

    assert_equal 2, @user.missions.accomplished.count
    assert_equal 1, journey.accomplished_missions.count
    assert_equal 50 + Mission::XP, journey.xp
  end

  test "status de região e fase: o que já passou nunca parece trancado" do
    on "2030-02-06"

    assert_equal :passed, journey.region_status(@alpha)
    assert_equal :current, journey.region_status(@beta)
    assert_equal :passed, journey.phase_status(phase("a1"))
    assert_equal :boss, journey.phase_status(phase("a2"))
    assert_equal :boss, journey.phase_status(phase("b1"))
  end

  test "fase futura fica por vir até a data dela" do
    on "2030-01-10"

    assert_equal :passed, journey.phase_status(phase("a1"))
    assert_equal :current, journey.phase_status(phase("a2"))
    assert_equal %i[ upcoming upcoming ], @beta.phases.map { journey.phase_status(it) }
  end

  test "o viajante está na fase atual mesmo com ela concluída, até o fim do mundo" do
    on "2030-01-23"
    walk "2030-01-22", 12

    assert_equal :completed, journey.phase_status(phase("a2"))
    assert journey.traveler_in?(phase("a2"))
    assert_not journey.traveler_in?(phase("a1"))
  end

  test "a região conclui na chegada, mesmo com o chefe esperando" do
    on "2030-01-22"
    walk "2030-01-08", 60

    assert journey.region_completed?(@alpha)
    assert_equal :completed, journey.region_status(@alpha)
    assert_equal :waiting, journey.boss_status(phase("a2"))
    assert_includes journey.achievement_keys, "region:alpha"
    assert_not_includes journey.achievement_keys, "phase:a2"
    assert_not journey.finished?
  end

  test "chefes vencidos antes da chegada não concluem a região" do
    on "2030-01-23"
    walk "2030-01-22", 20                            # fim da A1 e o feito da A2, no km 10 de 30

    assert @alpha.phases.all? { journey.phase_completed?(it) }
    assert_not journey.region_completed?(@alpha)
    assert_equal :current, journey.region_status(@alpha)
    assert_not_includes journey.achievement_keys, "region:alpha"
  end

  test "o mundo termina na chegada da última região, com chefes esperando e a primeira incompleta" do
    on "2030-02-10"
    walk "2030-02-05", 69
    assert_not journey.finished?
    assert journey.traveler_in?(phase("b1"))

    walk "2030-02-06", 1
    assert journey.finished?
    assert_not journey.region_completed?(@alpha)
    assert_equal :waiting, journey.boss_status(phase("b1"))
    assert_not journey.traveler_in?(phase("b1"))
  end

  test "mundo completo" do
    travel_whole_world @user, world: @world

    assert journey.finished?
    assert_equal "b2", journey.current_phase.key
    assert_equal 1, journey.phase_progress
    assert_equal 100, journey.position_km
    assert_equal 60 + 12 + 70 + 10, journey.total_km
    assert_nil journey.next_milestone
    assert_nil journey.km_to_next
    assert_equal [ :completed ], @world.phases.map { journey.phase_status(it) }.uniq
    assert_equal [ :completed ], @world.regions.map { journey.region_status(it) }.uniq
    assert_equal [ :defeated ], @world.phases.map { journey.boss_status(it) }.uniq
    assert_not journey.traveler_in?(phase("b2"))
    assert_equal @world.milestones, journey.reached_milestones
  end

  test "títulos entram nas conquistas depois dos milestones" do
    travel_whole_world @user, world: @world
    keys = journey.achievement_keys

    assert_equal "region:beta", keys[keys.index("title:andarilho") - 1]
  end

  test "léguas: 6 km cada pelo total, arredondando pra baixo" do
    on "2030-01-10"
    walk "2030-01-06", 9
    walk "2030-01-08", 40

    assert_equal 6, journey.leagues
  end

  private
    def on(date) = travel_to(date.to_date.noon)
    def journey = @user.journey(world: @world)
    def phase(key) = @world.phase(key)

    def walk(date, km, **options) = walk_on(@user, km, on: date.to_date, **options)
    def climb(date, climbs) = climb_on(@user, climbs, on: date.to_date)

    def done(week, kind)
      journey.week_progress(week).done(week.challenges.find { it.kind == kind })
    end

    # A forma da segunda região real: cada fase termina no marco da cidade de chegada.
    def world_of_plain_phases(*kms)
      phases = kms.map.with_index(1) do |km, number|
        { "key" => "p#{number}", "name" => "P#{number}", "km" => km,
          "landmarks" => [ { "key" => "p#{number}_end", "name" => "Fim #{number}", "at_km" => km, "story" => "x" } ] }
      end
      World.new([ { "key" => "plain", "name" => "Plana", "starts_on" => "2030-01-07", "phases" => phases } ])
    end

    def world_with_long_walk(km)
      data = YAML.load_file(Rails.root.join("test/world/01_alpha.yml"), permitted_classes: [ Date ])
      data["phases"].second["weeks"].first["challenges"]["long_walk"]["km"] = km
      World.new([ data ])
    end

    # O mundo de teste com outra semana 3, a do chefe da a2.
    def world_with(long_walk:, next_day_walk: nil, boss: nil)
      data = YAML.load_file(Rails.root.join("test/world/01_alpha.yml"), permitted_classes: [ Date ])
      a2 = data["phases"].second
      a2["boss"] = boss if boss
      a2["weeks"].third["challenges"] = { "long_walk" => long_walk, "next_day_walk" => next_day_walk }.compact.transform_values { { "km" => it } }
      World.new([ data ])
    end
end
