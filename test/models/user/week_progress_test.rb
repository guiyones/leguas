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

  test "nenhum desafio olha a carga" do
    progress = progress(@week2, walks: [ walk(3, load_kg: nil), walk(2, day: 1, load_kg: nil) ])

    assert_equal 5, challenge(@week2, :long_walk).load_kg
    assert progress.done?(challenge(@week2, :long_walk))
    assert progress.done?(challenge(@week2, :next_day_walk))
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

  test "semana sem desafios nunca fica completa" do
    week = World::Week.new({}, number: 1, region_number: 1, phase: @phase)

    assert_not progress(week).complete?
    assert_equal 0, progress(week).xp
  end

  private
    def progress(week, walks: [], stair_sessions: [])
      suggestion = User::LongWalkSuggestion.new(week, log: @user.training_log)
      User::WeekProgress.new(week, walks: walks, stair_sessions: stair_sessions, suggestion: suggestion)
    end

    # day conta da segunda-feira: 0 é segunda, 6 é domingo.
    def walk(km, day: 0, minutes: nil, load_kg: nil)
      Walk.new(km: km, walked_on: @week1.starts_on + day, load_kg: load_kg, duration_s: (minutes * 60 if minutes))
    end

    def challenge(week, kind) = week.challenges.find { it.kind == kind }

    def week_of(long_walk:, next_day_walk:)
      challenges = { "long_walk" => { "km" => long_walk }, "next_day_walk" => { "km" => next_day_walk } }
      World::Week.new({ "challenges" => challenges }, number: 1, region_number: 1, phase: @phase)
    end
end
