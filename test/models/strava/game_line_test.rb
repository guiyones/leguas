require "test_helper"

class Strava::GameLineTest < ActiveSupport::TestCase
  setup { @user = users(:viajante) }

  test "linha simples" do
    assert_equal "🥾 Léguas · +5,2 km na A Trilha do Vento Austral · Fase 1, km 5", line_for(5.24, days_ago: 1)
  end

  test "km inteiro sai sem casa decimal" do
    assert_match(/\+8 km/, line_for(8, days_ago: 1))
  end

  test "carimbo dourado quando conquista o trecho" do
    prepare_trecho

    assert line_for(5, days_ago: 0).end_with?(" · Carimbo dourado Ponta das Areias")
  end

  test "carimbo comum quando passa do marco sem os desafios" do
    walk_on @user, 1, 17

    assert line_for(5, days_ago: 0).end_with?(" · Carimbo Ponta das Areias")
  end

  test "chefe à vista" do
    walk_steady @user, 80

    assert_includes line_for(10, days_ago: 0), "Chefe à vista: O Primeiro Horizonte"
  end

  test "junta com a descrição" do
    assert_equal "L", Strava::GameLine.merge(nil, "L")
    assert_equal "L", Strava::GameLine.merge("  ", "L")
    assert_equal "Manhã boa\n\nL", Strava::GameLine.merge("Manhã boa\n", "L")
    assert_equal "Manhã boa\n🥾 Léguas · nova\nfim", Strava::GameLine.merge("Manhã boa\n🥾 Léguas · velha\nfim", "🥾 Léguas · nova")
  end

  private
    def prepare_trecho
      4.downto(2) { walk_on @user, it, 3, minutes: 40 }
      walk_on @user, 1, 8
    end

    def line_for(km, days_ago:)
      keys_before = @user.journey.achievement_keys
      walk = walk_on(@user, days_ago, km)
      Strava::GameLine.new(walk:, keys_before:, journey: @user.journey).to_s
    end
end
