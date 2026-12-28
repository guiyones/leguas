require "test_helper"

class User::LongWalkSuggestionTest < ActiveSupport::TestCase
  MONDAY = Date.new(2030, 1, 14)

  setup { @user = users(:viajante) }

  test "treino em dia: sugere o plano" do
    walked 17.5, on: MONDAY - 9            # teto 20,125 → 20

    assert_equal 19, suggestion.planned_km
    assert_equal 19, suggestion.km
    assert_not suggestion.capped?
    assert_equal 10, suggestion.next_day_km
  end

  test "depois de parado: sugere o teto" do
    walked 12, on: MONDAY - 20             # teto 13,8 → 14
    walked 7, on: MONDAY - 2

    assert_equal 14, suggestion.km
    assert suggestion.capped?
  end

  test "teto arredonda para meio km" do
    walked 12.5, on: MONDAY - 2            # teto 14,375 → 14,5

    assert_equal 14.5, suggestion.km
  end

  test "sem caminhada no mês: piso de 10 km" do
    assert_equal 10, suggestion.km
    assert suggestion.capped?
  end

  test "mais longa curta: piso de 10 km" do
    walked 6, on: MONDAY - 3               # teto 6,9 → 7

    assert_equal 10, suggestion.km
  end

  test "no piso só quando o teto fica abaixo dele e o plano pede mais" do
    assert suggestion.at_floor?
    assert_not suggestion(long_walk: 10).at_floor?

    walked 8.7, on: MONDAY - 3             # teto 10,005 → 10
    assert_equal 10, suggestion.km
    assert_not suggestion.at_floor?
  end

  test "plano abaixo do piso não sobe" do
    suggestion = suggestion(long_walk: 8, next_day_walk: 5)

    assert_equal 8, suggestion.km
    assert_not suggestion.capped?
    assert_equal 5, suggestion.next_day_km
  end

  test "dia seguinte cai na mesma proporção" do
    walked 12, on: MONDAY - 20

    assert_equal 14, suggestion.km
    assert_equal 7.5, suggestion.next_day_km   # 10 × 14/19 = 7,37
  end

  test "caminhada do próprio dia da segunda não entra na janela" do
    walked 12, on: MONDAY - 1
    walked 17.5, on: MONDAY

    assert_equal 14, suggestion.km
    assert_equal 7.5, suggestion.next_day_km
  end

  test "a janela começa 30 dias antes da segunda" do
    walked 17.5, on: MONDAY - 31
    assert_equal 10, suggestion.km

    walked 12, on: MONDAY - 30
    assert_equal 14, suggestion.km
  end

  test "plano com meio km" do
    walked 17.5, on: MONDAY - 9

    assert_equal 14.5, suggestion(long_walk: 14.5).km
  end

  test "semana sem longa ou sem dia seguinte" do
    without_next_day = suggestion(long_walk: 19)
    assert_equal 10, without_next_day.km
    assert_nil without_next_day.next_day_km

    without_long_walk = suggestion(walks: nil)
    assert_nil without_long_walk.planned_km
    assert_nil without_long_walk.km
    assert_not without_long_walk.capped?
    assert_nil without_long_walk.next_day_km
  end

  test "km para o chefe: a longa, somada ao dia seguinte no de dias seguidos" do
    walked 17.5, on: MONDAY - 9

    assert_equal 19, suggestion.km_for(boss("distance"))
    assert_equal 29, suggestion.km_for(boss("consecutive_days"))
    assert_equal 19, suggestion(long_walk: 19).km_for(boss("consecutive_days"))
    assert_nil suggestion.km_for(boss("climb"))
    assert_nil suggestion(walks: nil).km_for(boss("distance"))
  end

  private
    def boss(kind)
      World::Boss.new({ "name" => "B", "kind" => kind, "km" => 24, "days" => 2, "load_kg" => 0, "climb_m" => 100 }, phase: nil)
    end

    # insert! pula os callbacks de Walk: aqui só interessa o que o diário lê do banco.
    def walked(km, on:)
      @user.walks.insert!({ km: km, walked_on: on })
    end

    def suggestion(**challenges)
      challenges = { long_walk: 19, next_day_walk: 10 } if challenges.empty?

      User::LongWalkSuggestion.new(week_with(challenges), log: User::TrainingLog.new(@user))
    end

    # A semana 2 da região Alfa, que começa em MONDAY, com outros desafios.
    def week_with(challenges)
      data = YAML.load_file(Rails.root.join("test/world/01_alpha.yml"), permitted_classes: [ Date ])
      data["phases"].second["weeks"].second["challenges"] = challenges.to_h { |kind, km| [ kind.to_s, { "km" => km }.compact ] }

      World.new([ data ]).week_on(MONDAY)
    end
end
