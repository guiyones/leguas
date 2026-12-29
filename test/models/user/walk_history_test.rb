require "test_helper"

# Mundo de teste: Alfa de 7/1 a 3/2/2030, 60 km reais para 30 de mapa, 4 semanas; o ensaio da
# A2 vale desde 21/1. Beta, a viagem, a partir de 4/2, sem semanas.
class User::WalkHistoryTest < ActiveSupport::TestCase
  setup do
    @user = users(:viajante)
    play_test_world on: "2030-02-20"
  end

  test "um grupo por semana com registro, da mais nova para a mais antiga" do
    first = walk "2030-01-08", 4
    second = walk "2030-01-13", 5
    third = walk "2030-01-21", 6

    assert_equal [ 3, 1 ], history.groups.map { it.week.region_number }
    assert_equal [ [ third ], [ second, first ] ], history.groups.map(&:entries)
    assert_equal [ 6, 9 ], history.groups.map(&:km)
    assert history.groups.none?(&:trip?)
  end

  test "sem nada registrado não há grupos nem outras" do
    assert_empty history.groups
    assert_empty history.others
  end

  test "a escada entra no grupo do dia dela, e semana só com escada vira grupo com 0 km" do
    walk = walk "2030-01-08", 4
    climb = climb "2030-01-09", 5
    lone_climb = climb "2030-01-15", 5

    assert_equal [ [ lone_climb ], [ climb, walk ] ], history.groups.map(&:entries)
    assert_equal [ 0, 4 ], history.groups.map(&:km)
  end

  test "as caminhadas da viagem ficam num grupo só" do
    training = walk "2030-02-03", 5
    first = walk "2030-02-04", 20
    last = walk "2030-02-13", 15
    trip, week = history.groups

    assert trip.trip?
    assert_nil trip.week
    assert_equal World.current.trip, trip.region
    assert_equal [ last, first ], trip.entries
    assert_equal 35, trip.km
    assert_equal [ 4, [ training ] ], [ week.week.region_number, week.entries ]
  end

  test "o que veio antes do começo fica nas outras, com as escadas" do
    old = walk "2029-12-28", 5
    climb = climb "2030-01-06", 5
    counted = walk "2030-01-07", 4

    assert_equal [ climb, old ], history.others
    assert_equal [ counted ], history.groups.flat_map(&:entries)
  end

  test "o que veio depois do último dia fica nas outras, com as escadas, e fora dos totais" do
    travel_to Date.new(2030, 4, 2).noon
    last = walk "2030-03-31", 4
    late = walk "2030-04-01", 5
    climb = climb "2030-04-02", 5

    assert_equal [ climb, late ], history.others
    assert_equal [ [ last ] ], history.groups.map(&:entries)
    assert_equal [ 4, 4, 0 ], [ history.journey.total_km, history.longest_km, history.climbed_m ]
  end

  test "as outras são as que estão fora de todas as peregrinações, seja qual for a mostrada" do
    play_two_test_worlds on: "2030-04-20"
    before, first, between, second = [ "2030-01-06", "2030-03-31", "2030-04-08", "2030-04-15" ].map { walk it, 4 }
    alpha, gamma = World.all.map { history(world: it) }

    assert_equal [ [ between, before ] ] * 2, [ alpha.others, gamma.others ]
    assert_equal [ [ first ], [ second ] ], [ alpha, gamma ].map { it.groups.flat_map(&:entries) }
  end

  test "a soma dos grupos é o total da jornada" do
    [ "2029-12-28", "2030-01-07", "2030-01-13", "2030-01-14", "2030-02-03", "2030-02-04", "2030-02-19" ].each { walk it, 3.35 }
    climb "2030-01-22", 5

    assert_equal BigDecimal("20.1"), history.journey.total_km
    assert_equal history.journey.total_km, history.groups.sum(&:km)
  end

  test "a cidade fica na última caminhada do dia em que foi alcançada" do
    before = walk "2030-01-08", 5
    morning = walk "2030-01-10", 4                       # já passa dos 8 km do Marco A1
    evening = walk "2030-01-10", 1
    after = walk "2030-01-11", 1

    assert_equal [ [], [], [ "landmark:a1_mark" ], [] ], feat_keys(before, morning, evening, after)
  end

  test "ensaio e cidade no mesmo dia: o ensaio primeiro" do
    walk "2030-01-08", 20
    walk = walk "2030-01-22", 12

    assert_equal [ %w[ phase:a2 landmark:a2_mark ] ], feat_keys(walk)
    assert_equal World.current.phase("a2"), history.feats_of(walk).first.subject
  end

  test "o ensaio de uma caminhada só fica na que o cumpriu, e a cidade continua na última do dia" do
    walk "2030-01-08", 20
    morning = walk "2030-01-22", 12
    evening = walk "2030-01-22", 1

    assert_equal [ %w[ phase:a2 ], %w[ landmark:a2_mark ] ], feat_keys(morning, evening)
  end

  test "com duas que cumprem o ensaio no mesmo dia, ele fica na primeira" do
    short, first, second = walk("2030-01-22", 1), walk("2030-01-22", 12), walk("2030-01-22", 13)

    assert_equal [ [], %w[ phase:a2 ], [] ], feat_keys(short, first, second).map { it - %w[ landmark:a1_mark landmark:a2_mark ] }
  end

  test "o ensaio de dias seguidos, que nenhuma caminhada cumpre sozinha, fica na última do último dia" do
    first = walk "2030-02-04", 4, load_kg: 5
    morning = walk "2030-02-05", 5, load_kg: 5
    evening = walk "2030-02-05", 1

    assert_equal [ [], [], %w[ phase:b2 ] ], feat_keys(first, morning, evening)
  end

  test "carimbo da semana e chegada não são feitos de uma caminhada" do
    week = [ walk("2030-01-07", 3), walk("2030-01-08", 2, minutes: 40), walk("2030-01-09", 2, minutes: 40) ]
    trip = (4..10).map { walk Date.new(2030, 2, it), 10 }         # os 70 km da Beta

    assert_equal World.current.weeks.first, history.journey.completed_weeks.first
    assert_equal Date.new(2030, 2, 10), history.journey.region_completed_on(World.current.trip)
    assert_equal [ [], [], [], [] ], feat_keys(*week, trip.last)
  end

  test "caminhada de antes do começo não tem feito" do
    assert_equal [ [] ], feat_keys(walk("2029-12-28", 40))
  end

  test "no mundo de verdade, 28/12 fica nas outras e de 2 a 7/5 é a viagem" do
    World.current = World.load(World::ROOT)
    travel_to Date.new(2027, 5, 7).noon
    old = walk "2026-12-28", 5
    training = walk "2027-05-01", 3
    trip = (2..7).map { walk Date.new(2027, 5, it), 20 }

    assert_equal [ old ], history.others
    assert_equal [ trip.reverse, [ training ] ], history.groups.map(&:entries)
    assert_equal [ true, false ], history.groups.map(&:trip?)
  end

  test "o papel de cada caminhada na semana dela" do
    long, short = walk("2030-01-07", 3), walk("2030-01-08", 2, minutes: 40)
    trip, old = walk("2030-02-05", 20), walk("2030-01-02", 20)

    assert_equal [ :long_walk, :walks, nil, nil ], [ long, short, trip, old ].map { history.role_of(it) }
  end

  test "os totais são só da peregrinação, e a subida soma a das escadas" do
    walk "2029-12-28", 40, minutes: 400
    walk("2030-01-08", 5, minutes: 60).update_column(:elevation_gain_m, 30)
    walk("2030-02-05", BigDecimal("12.5"), minutes: 150).update_column(:elevation_gain_m, 100)
    walk "2030-02-06", 3
    climb "2030-01-06", 10
    climb "2030-01-09", 10                               # 10 × 50 × 0,17 = 85 m

    assert_equal 3, history.walks.size
    assert_equal 210 * 60, history.walked_s
    assert_equal 215, history.climbed_m
    assert_equal BigDecimal("12.5"), history.longest_km
    assert_equal [ 5, BigDecimal("15.5") ], [ history.training_km, history.trip_km ]
    assert_equal 60, history.training_planned_km
  end

  test "sem nada registrado os totais são zero, e não há a mais longa" do
    assert_equal [ 0, 0, 0, nil ], [ history.walks.size, history.walked_s, history.climbed_m, history.longest_km ]
    assert_equal [ 0, 0 ], [ history.training_km, history.trip_km ]
  end

  # Sem isto, haveria um grupo que não é semana nem viagem.
  test "no mundo de verdade, todo dia do treino cai numa semana" do
    world = World.load(World::ROOT)

    assert((world.starts_on...world.trip.starts_on).all? { world.week_on(it) })
  end

  private
    def history(world: World.current) = User::WalkHistory.new(@user, world: world)
    def feat_keys(*walks) = walks.map { |walk| history.feats_of(walk).map(&:key) }

    def walk(date, km, **options) = walk_on(@user, km, on: date.to_date, **options)
    def climb(date, climbs) = climb_on(@user, climbs, on: date.to_date)
end
