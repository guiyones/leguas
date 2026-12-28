require "test_helper"

class World::WeekTest < ActiveSupport::TestCase
  test "rótulos dos desafios" do
    assert_equal "3 caminhadas de 40 min", challenge(:walks, count: 3, min_minutes: 40).label
    assert_equal "Longa de 8 km", challenge(:long_walk, km: 8).label
    assert_equal "Longa de 14,5 km", challenge(:long_walk, km: 14.5).label
    assert_equal "Longa de 14 km", challenge(:long_walk, km: 19).label(km: 14)
    assert_equal "No dia seguinte, 6 km", challenge(:next_day_walk, km: 6).label
    assert_equal "No dia seguinte, 7,5 km", challenge(:next_day_walk, km: 7.5).label
    assert_equal "No dia seguinte, 7,5 km", challenge(:next_day_walk, km: 10).label(km: 7.5)
    assert_equal "1 sessão de escada", challenge(:stairs, count: 1).label
    assert_equal "2 sessões de escada", challenge(:stairs, count: 2).label
  end

  test "xp máximo de cada desafio" do
    assert_equal 45, challenge(:walks, count: 3, min_minutes: 40).max_xp
    assert_equal 30, challenge(:long_walk, km: 8).max_xp
    assert_equal 30, challenge(:next_day_walk, km: 6).max_xp
    assert_equal 30, challenge(:stairs, count: 2).max_xp
  end

  test "xp máximo vem da mesma tabela do progresso da semana" do
    assert_equal 3 * User::WeekProgress::WALK_XP, challenge(:walks, count: 3, min_minutes: 40).max_xp
    assert_equal User::WeekProgress::LONG_WALK_XP, challenge(:long_walk, km: 8).max_xp
    assert_equal 2 * User::WeekProgress::STAIRS_XP, challenge(:stairs, count: 2).max_xp
    assert_not World::Challenge.const_defined?(:XP_PER_SESSION, false)
  end

  test "semana cobre de segunda a domingo" do
    week = alpha.weeks.second

    assert_equal Date.new(2030, 1, 14), week.starts_on
    assert_equal Date.new(2030, 1, 20), week.ends_on
    assert_not week.covers?(Date.new(2030, 1, 13))
    assert week.covers?(Date.new(2030, 1, 14))
    assert week.covers?(Date.new(2030, 1, 20))
    assert_not week.covers?(Date.new(2030, 1, 21))
  end

  test "só a semana do chefe é semana de chefe" do
    assert_equal [ false, false, true, false ], alpha.weeks.map(&:boss?)
  end

  test "fase com semanas e sem chefe não tem semana de chefe" do
    data = { "key" => "x", "starts_on" => "2030-01-07", "phases" => [ { "key" => "x1", "km" => 5, "weeks" => [ {} ] } ] }

    assert_not World.new([ data ]).regions.first.weeks.first.boss?
  end

  test "semana do mundo de teste tem os desafios na ordem" do
    a2 = test_world.phase("a2")

    assert_equal %i[ long_walk walks ], a2.weeks.first.challenges.map(&:kind)
    assert_equal %i[ long_walk next_day_walk walks stairs ], a2.weeks.second.challenges.map(&:kind)
    assert_equal 2, a2.weeks.second.challenges.second.km
    assert_same a2, a2.weeks.first.phase
  end

  test "km da longa do plano, quando a semana tem uma" do
    assert_equal 3, alpha.weeks.first.long_walk_km
    assert_nil build_week({ "walks" => { "count" => 2, "min_minutes" => 40 } }).long_walk_km
  end

  test "dia da longa: sábado, ou o que a semana disser contando de segunda" do
    assert_equal Date.new(2030, 1, 12), alpha.weeks.first.long_walk_on

    data = world_data("01_alpha")
    data["phases"].second["weeks"].first["long_walk_weekday"] = 0
    assert_equal Date.new(2030, 1, 7), World.new([ data ]).weeks.first.long_walk_on
  end

  test "dia da longa fora da semana é inválido, dizendo a semana" do
    [ -1, 7, "sábado", 2.5 ].each do |weekday|
      error = assert_raises(World::Invalid) { build_week({}, region_number: 6, long_walk_weekday: weekday) }

      assert_equal "semana 6: long_walk_weekday vai de 0 (segunda) a 6 (domingo), veio #{weekday}", error.message
    end
  end

  test "chave desconhecida em challenges levanta Invalid" do
    assert_raises(World::Invalid) { build_week({ "foo" => { "count" => 1 } }) }
  end

  test "longa e dia seguinte sem km são inválidos, dizendo a semana" do
    [ { "long_walk" => {} }, { "long_walk" => { "km" => 10 }, "next_day_walk" => {} } ].each do |challenges|
      error = assert_raises(World::Invalid) { build_week(challenges, region_number: 6) }

      assert_equal "semana 6: falta km em #{challenges.keys.last}", error.message
    end
  end

  test "dia seguinte sem longa na semana é inválido, dizendo a semana" do
    error = assert_raises(World::Invalid) { build_week({ "next_day_walk" => { "km" => 5 } }, region_number: 6) }

    assert_equal "semana 6: next_day_walk precisa de long_walk na mesma semana", error.message
  end

  private
    def alpha = test_world.region("alpha")

    def challenge(kind, **attrs)
      World::Challenge.new(kind:, count: nil, min_minutes: nil, km: nil, **attrs)
    end

    def build_week(challenges, region_number: 1, **data)
      World::Week.new({ "challenges" => challenges, **data.stringify_keys }, number: 1, region_number: region_number, phase: nil)
    end
end
