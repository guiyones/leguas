require "test_helper"

class User::TrainingLogTest < ActiveSupport::TestCase
  setup { @user = users(:viajante) }

  test "entries_newest_first mistura e ordena caminhadas e sessões" do
    old_walk = walk_on @user, 3, 5
    climb = climb_on @user, 2, 4
    first_today = walk_on @user, 0, 2
    later_today = climb_on @user, 0, 3
    later_today.update_column(:created_at, first_today.created_at + 1.minute)

    assert_equal [ later_today, first_today, climb, old_walk ], User::TrainingLog.new(@user).entries_newest_first
  end

  test "entries_newest_first só dos dias pedidos" do
    walk_on @user, 3, 5
    climb = climb_on @user, 2, 4
    walk = walk_on @user, 0, 2

    assert_equal [ walk, climb ], User::TrainingLog.new(@user).entries_newest_first([ Date.current - 2, Date.current ])
  end

  test "registradas no mesmo instante, a última do dia é a mesma na lista e no diário" do
    freeze_time
    walks = Array.new(20) { walk_on @user, 0, 1 }
    log = User::TrainingLog.new(@user)

    assert_equal walks, log.walks_on(Date.current)
    assert_equal walks.reverse, log.entries_newest_first
  end

  test "agrupa por dia" do
    walk_on @user, 2, 5
    walk_on @user, 2, 4.5
    climb_on @user, 1, 10
    climb_on @user, 1, 2

    log = User::TrainingLog.new(@user)

    assert_equal [ Date.current - 2, Date.current - 1 ], log.dates
    assert_equal 9.5, log.km_on(Date.current - 2)
    assert_equal 0, log.km_on(Date.current - 1)
    assert_equal 2, log.walks_on(Date.current - 2).size
    assert_equal [], log.walks_on(Date.current - 1)
    assert_equal 2, log.stair_sessions_on(Date.current - 1).size
  end

  test "as caminhadas vêm por data e, no mesmo dia, pela ordem em que foram registradas" do
    today = walk_on @user, 0, 5
    second = walk_on @user, 1, 5
    first = walk_on @user, 1, 5
    first.update_column(:created_at, second.created_at - 1.minute)

    log = User::TrainingLog.new(@user)

    assert_equal [ first, second, today ], log.walks
    assert_equal [ first, second ], log.walks_on(Date.current - 1)
  end

  test "longest_km é a caminhada mais longa do período, não a soma do dia" do
    today = Date.current
    # insert! pula os callbacks de Walk: aqui só interessa o que o diário lê do banco.
    [ [ 9, 20 ], [ 5, 8.5 ], [ 5, 4 ], [ 2, 6 ], [ 0, 15 ] ].each do |days_ago, km|
      @user.walks.insert!({ km: km, walked_on: today - days_ago })
    end
    log = User::TrainingLog.new(@user)

    assert_equal 8.5, log.longest_km((today - 8)..(today - 1))
    assert_equal 20, log.longest_km((today - 9)..today)
    assert_equal 15, log.longest_km(today..today)
    assert_equal 0, log.longest_km((today - 30)..(today - 10))
    assert_kind_of BigDecimal, log.longest_km((today - 30)..(today - 10))
  end

  test "memoizado no usuário e renovado quando um registro muda" do
    log = @user.training_log
    assert_same log, @user.training_log

    walk_on @user, 1, 5
    assert_equal [ Date.current - 1 ], @user.training_log.dates

    climb_on @user, 0, 1
    assert_equal [ Date.current - 1, Date.current ], @user.training_log.dates
  end
end
