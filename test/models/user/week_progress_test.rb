require "test_helper"

class User::WeekProgressTest < ActiveSupport::TestCase
  setup do
    @user = users(:viajante)
    @phase = test_world.phase("a2")
    @week1, @week2 = @phase.weeks.first(2)
  end

  test "longa vale em qualquer dia da semana" do
    7.times do |day|
      progress = progress(@week1, walks: [ walk(3, day: day) ])

      assert progress.done?(challenge(@week1, :long_walk)), "dia #{day}"
    end
  end

  test "longa abaixo da sugerida não conta" do
    progress = progress(@week1, walks: [ walk(2.9), walk(2.9, day: 1) ])

    assert_equal 0, progress.done(challenge(@week1, :long_walk))
    assert_not progress.done?(challenge(@week1, :long_walk))
  end

  test "longa e dia seguinte comparam o km que a tela mostra: 9,96 aparece como 10" do
    week = week_of(long_walk: 10, next_day_walk: 5)

    assert_equal [ 1, 1 ], done(progress(week, walks: [ walk(9.96), walk(4.96, day: 1) ]))
    assert_equal [ 1, 0 ], done(progress(week, walks: [ walk(9.96), walk(4.94, day: 1) ]))
    assert_equal [ 0, 0 ], done(progress(week, walks: [ walk(9.94), walk(4.96, day: 1) ]))
  end

  test "desafio de longa usa a sugerida quando ela é menor que o plano" do
    week = week_of(long_walk: 19, next_day_walk: 10)
    walk_on @user, 12, on: week.starts_on - 5                # sugere 14, e 7,5 no dia seguinte
    short = progress(week, walks: [ walk(13.5), walk(7.5, day: 1) ])
    enough = progress(week, walks: [ walk(14), walk(7.5, day: 1) ])

    assert_not short.done?(challenge(week, :long_walk))
    assert enough.done?(challenge(week, :long_walk))
    assert enough.done?(challenge(week, :next_day_walk))
    assert_equal [ 14, 7.5 ], week.challenges.first(2).map { enough.target_km(it) }
  end

  test "dia seguinte só conta no dia logo depois da longa" do
    next_day = challenge(@week2, :next_day_walk)

    assert progress(@week2, walks: [ walk(3, day: 2), walk(2, day: 3) ]).done?(next_day)
    assert_not progress(@week2, walks: [ walk(3, day: 2), walk(2, day: 1) ]).done?(next_day)
    assert_not progress(@week2, walks: [ walk(3, day: 2), walk(2, day: 4) ]).done?(next_day)
    assert_not progress(@week2, walks: [ walk(3, day: 2), walk(2, day: 2) ]).done?(next_day)
    assert_not progress(@week2, walks: [ walk(3, day: 2), walk(1.9, day: 3) ]).done?(next_day)
  end

  test "dia seguinte só conta com a longa feita" do
    progress = progress(@week2, walks: [ walk(2.9), walk(2.5, day: 1) ])

    assert_not progress.done?(challenge(@week2, :next_day_walk))
  end

  test "longa no domingo: o dia seguinte fica fora da semana e não conta" do
    travel_to Date.new(2030, 1, 22).noon
    walk_on @user, 3, on: @week2.ends_on
    walk_on @user, 2, on: @week2.ends_on + 1
    progress = @user.journey(world: test_world).week_progress(@week2)

    assert progress.done?(challenge(@week2, :long_walk))
    assert_not progress.done?(challenge(@week2, :next_day_walk))
  end

  test "segunda caminhada comprida conta nas caminhadas da semana" do
    progress = progress(@week1, walks: [ walk(9, minutes: 90), walk(8, day: 3, minutes: 80) ])

    assert_equal 1, progress.done(challenge(@week1, :walks))
  end

  test "a longa e a do dia seguinte não contam nas caminhadas da semana" do
    walks = [ walk(3, minutes: 45), walk(2, day: 1, minutes: 45) ]

    assert_equal 0, progress(@week2, walks: walks).done(challenge(@week2, :walks))
    assert_equal 1, progress(@week2, walks: walks + [ walk(1, day: 1, minutes: 40) ]).done(challenge(@week2, :walks))
  end

  test "semana sem desafio de dia seguinte: a caminhada depois da longa conta nas da semana" do
    progress = progress(@week1, walks: [ walk(3, minutes: 45), walk(2, day: 1, minutes: 45) ])

    assert_equal 1, progress.done(challenge(@week1, :walks))
  end

  test "duas caminhadas no mesmo dia: só a maior é a longa" do
    progress = progress(@week2, walks: [ walk(3, minutes: 40), walk(4, minutes: 40), walk(2, day: 1) ])

    assert_equal 1, progress.done(challenge(@week2, :long_walk))
    assert_equal 1, progress.done(challenge(@week2, :walks))
    assert progress.done?(challenge(@week2, :next_day_walk))
  end

  test "empate na mais longa: a primeira é a longa" do
    progress = progress(@week2, walks: [ walk(3, day: 1), walk(3, day: 4), walk(2, day: 2) ])

    assert progress.done?(challenge(@week2, :next_day_walk))
  end

  test "caminhada maior no dia seguinte não desfaz a longa" do
    week = uncapped_week_of(long_walk: 14.5, next_day_walk: 6, walks: 3)
    progress = progress(week, walks: [ walk(14.5, day: 5, minutes: 170), walk(15, day: 6, minutes: 180) ])

    assert_equal [ 1, 1, 0 ], done(progress)
  end

  test "o par cumprido vale mais que uma caminhada maior depois dele" do
    week = uncapped_week_of(long_walk: 14.5, next_day_walk: 6, walks: 1)
    pair = [ walk(14.5, day: 2, minutes: 170), walk(6, day: 3, minutes: 70) ]
    progress = progress(week, walks: pair + [ walk(15, day: 5, minutes: 180) ])

    assert_equal [ 1, 1, 1 ], done(progress)
    assert progress.conquered?
  end

  test "entre dois pares cumpridos, a longa é a maior" do
    week = week_of(long_walk: 10, next_day_walk: 5, walks: 3)
    progress = progress(week, walks: [ walk(10, minutes: 120), walk(5, day: 1, minutes: 60),
      walk(12, day: 3, minutes: 140), walk(6, day: 4, minutes: 30) ])

    assert_equal [ 1, 1, 2 ], done(progress)       # as duas primeiras; a de 30 min é o dia seguinte
  end

  test "sem longa, a mais comprida conta nas caminhadas da semana" do
    week = week_of(long_walk: 10, walks: 2)

    assert_equal [ 0, 1 ], done(progress(week, walks: [ walk(4.5, day: 1, minutes: 45) ]))
  end

  test "semana que fecha sem longa conta todas as caminhadas" do
    week = week_of(long_walk: 10, next_day_walk: 5, walks: 3)
    walks = [ 1, 3, 5 ].map { walk(4.5, day: it, minutes: 45) }

    assert_equal [ 0, 0, 3 ], done(progress(week, walks: walks))
  end

  test "dia seguinte abaixo do pedido conta nas caminhadas da semana" do
    week = week_of(long_walk: 10, next_day_walk: 5, walks: 3)
    progress = progress(week, walks: [ walk(10, minutes: 120), walk(4.5, day: 1, minutes: 45) ])

    assert_equal [ 1, 0, 1 ], done(progress)
  end

  test "caminhada nova nunca tira desafio já feito" do
    week = week_of(long_walk: 10, next_day_walk: 5, walks: 2)

    [ nil, 4.5, 6, 10, 12 ].repeated_permutation(5) do |kms|
      walks = kms.each_with_index.filter_map { |km, day| walk(km, day: day, minutes: km * 12) if km }
      steps = (0..walks.size).map { done(progress(week, walks: walks.first(it))) }

      steps.each_cons(2) do |before, after|
        assert before.zip(after).all? { |had, has| has >= had }, "#{kms.inspect}: #{steps.inspect}"
      end
    end
  end

  test "carimbo ganho fica, mesmo com a caminhada nova sendo de um dia anterior" do
    week = week_of(long_walk: 10, next_day_walk: 5, walks: 2)
    walks = [ walk(10, minutes: 120), walk(5, day: 1, minutes: 60), walk(5, day: 3, minutes: 60), walk(6, day: 5, minutes: 70) ]
    assert progress(week, walks: walks).conquered?

    7.times do |day|
      later = walk(12, day: day, minutes: 140)
      assert progress(week, walks: (walks + [ later ]).sort_by(&:walked_on)).conquered?, "dia #{day}"
    end
  end

  test "caminhadas contam pelo tempo, até o count" do
    long = walk(3)
    few = [ long, walk(2, minutes: 40), walk(2, minutes: 39), walk(2) ]
    many = [ long, *Array.new(3) { walk(2, minutes: 40) } ]

    assert_equal 1, progress(@week1, walks: few).done(challenge(@week1, :walks))
    assert_not progress(@week1, walks: few).done?(challenge(@week1, :walks))
    assert_equal 2, progress(@week1, walks: many).done(challenge(@week1, :walks))
    assert progress(@week1, walks: many).done?(challenge(@week1, :walks))
  end

  test "escada: cada sessão até o count" do
    stairs = challenge(@week2, :stairs)
    sessions = [ StairSession.new(climbs: 5), StairSession.new(climbs: 5) ]

    assert_equal 1, progress(@week2, stair_sessions: sessions).done(stairs)
    assert_equal 0, progress(@week2).done(stairs)
  end

  test "xp soma os desafios e o carimbo da semana completa" do
    incomplete = progress(@week2, walks: [ walk(3), walk(2, day: 1), walk(2, day: 3, minutes: 40) ])
    complete = progress(@week1, walks: [ walk(3), walk(2, day: 2, minutes: 40), walk(2, day: 3, minutes: 40) ])

    assert_equal 30 + 30 + 15, incomplete.xp
    assert_equal 30 + 2 * 15 + 50, complete.xp
  end

  test "carimbo sai quando todos os desafios estão feitos" do
    walks = [ walk(3), walk(2, day: 1), walk(2, day: 2, minutes: 40), walk(2, day: 3, minutes: 40) ]
    stairs = [ StairSession.new(climbs: 5) ]

    assert progress(@week2, walks: walks, stair_sessions: stairs).conquered?
    assert_not progress(@week2, walks: walks).conquered?
    walks.each { |missing| assert_not progress(@week2, walks: walks - [ missing ], stair_sessions: stairs).conquered? }
  end

  test "a data é a do primeiro dia com todos os desafios feitos" do
    walks = [ walk(3), walk(2, day: 1), walk(2, day: 2, minutes: 40), walk(2, day: 3, minutes: 40), walk(9, day: 6, minutes: 90) ]
    stairs = ->(day) { [ StairSession.new(climbs: 5, climbed_on: @week2.starts_on + day) ] }
    walks.each { it.walked_on += 7 }

    assert_equal @week2.starts_on + 3, progress(@week2, walks: walks, stair_sessions: stairs.(0)).conquered_on
    assert_equal @week2.starts_on + 5, progress(@week2, walks: walks, stair_sessions: stairs.(5)).conquered_on
    assert_nil progress(@week2, walks: walks).conquered_on
  end

  test "a data segue a longa reduzida pela regra dos 30 dias" do
    week = week_of(long_walk: 19, next_day_walk: 10)
    walk_on @user, 12, on: week.starts_on - 5                # sugere 14, e 7,5 no dia seguinte
    pair = [ walk(14, day: 1), walk(7.5, day: 2) ]

    assert_equal week.starts_on + 2, progress(week, walks: pair + [ walk(19, day: 4), walk(10, day: 5) ]).conquered_on
    assert_nil progress(week, walks: [ walk(13.5, day: 1), walk(7.5, day: 2) ]).conquered_on
  end

  test "a data existe só na semana conquistada, e é o dia em que ela ficou completa" do
    week = week_of(long_walk: 10, next_day_walk: 5, walks: 1)

    [ nil, 4.5, 6, 10, 12 ].repeated_permutation(5) do |kms|
      walks = kms.each_with_index.filter_map { |km, day| walk(km, day: day, minutes: km * 12) if km }
      progress = progress(week, walks: walks)
      completing_index = walks.each_index.find { progress(week, walks: walks.first(it + 1)).conquered? }
      completing_walk = walks[completing_index] if completing_index

      assert_equal progress.conquered?, progress.conquered_on.present?, kms.inspect
      assert_equal [ completing_walk&.walked_on ], [ progress.conquered_on ], kms.inspect
    end
  end

  test "o papel de cada caminhada: a longa, a do dia seguinte e as da semana" do
    week = week_of(long_walk: 10, next_day_walk: 5, walks: 1)
    long, next_day = walk(10, minutes: 120), walk(5, day: 1, minutes: 60)
    others = [ walk(4, day: 1, minutes: 45), walk(4, day: 3, minutes: 50), walk(12, day: 5, minutes: 140) ]
    short, untimed = walk(4, day: 4, minutes: 44), walk(4, day: 4)
    progress = progress(week, walks: [ long, next_day, *others, short, untimed ])

    assert_equal :long_walk, progress.role_of(long)
    assert_equal :next_day_walk, progress.role_of(next_day)
    assert_equal [ :walks ] * 3, others.map { progress.role_of(it) }     # a semana só pede uma
    assert_nil progress.role_of(short)
    assert_nil progress.role_of(untimed)
  end

  test "a longa e a do dia seguinte têm papel mesmo sem tempo" do
    week = week_of(long_walk: 10, next_day_walk: 5, walks: 1)
    walks = [ walk(10), walk(5, day: 1) ]

    assert_equal %i[ long_walk next_day_walk ], walks.map { progress(week, walks: walks).role_of(it) }
  end

  test "sem longa cumprida, a mais comprida é uma das caminhadas da semana" do
    walk = walk(9, minutes: 100)

    assert_equal :walks, progress(week_of(long_walk: 10, walks: 2), walks: [ walk ]).role_of(walk)
  end

  test "semana que não pede o papel não o dá" do
    long, next_day = walk(10, minutes: 120), walk(5, day: 1, minutes: 60)
    walks = [ long, next_day ]
    empty_week = World::Week.new({}, number: 1, region_number: 1, phase: @phase)

    assert_nil progress(week_of(long_walk: 10), walks: walks).role_of(next_day)
    assert_equal :walks, progress(week_of(long_walk: 10, walks: 2), walks: walks).role_of(next_day)
    assert_equal [ nil, nil ], walks.map { progress(empty_week, walks: walks).role_of(it) }
  end

  test "caminhada de outra semana não tem papel" do
    week = week_of(long_walk: 10, walks: 2)

    assert_nil progress(week, walks: [ walk(10) ]).role_of(walk(4, day: 9, minutes: 60))
  end

  test "semana sem desafios nunca é conquistada" do
    week = World::Week.new({}, number: 1, region_number: 1, phase: @phase)

    assert_not progress(week).conquered?
    assert_nil progress(week).conquered_on
    assert_equal 0, progress(week).xp
  end

  private
    def progress(week, walks: [], stair_sessions: [])
      suggestion = User::LongWalkSuggestion.new(week, log: @user.training_log)
      User::WeekProgress.new(week, walks: walks, stair_sessions: stair_sessions, suggestion: suggestion)
    end

    # day conta da segunda-feira: 0 é segunda, 6 é domingo.
    def walk(km, day: 0, minutes: nil)
      Walk.new(km: km, walked_on: @week1.starts_on + day, duration_s: (minutes * 60 if minutes))
    end

    def challenge(week, kind) = week.challenges.find { it.kind == kind }

    # Os desafios na ordem da semana: longa, dia seguinte (se houver) e caminhadas.
    def done(progress) = progress.week.challenges.map { progress.done(it) }

    # Com uma caminhada comprida antes da semana, a sugerida é a do plano.
    def uncapped_week_of(**challenges)
      walk_on @user, 20, on: @week1.starts_on - 5
      week_of(**challenges)
    end

    def week_of(long_walk:, next_day_walk: nil, walks: nil)
      challenges = { "long_walk" => { "km" => long_walk } }
      challenges["next_day_walk"] = { "km" => next_day_walk } if next_day_walk
      challenges["walks"] = { "count" => walks, "min_minutes" => 45 } if walks
      World::Week.new({ "challenges" => challenges }, number: 1, region_number: 1, phase: @phase)
    end
end
