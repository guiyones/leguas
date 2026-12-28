require "test_helper"

class Strava::GameLineTest < ActiveSupport::TestCase
  setup do
    play_test_world on: "2030-01-22"   # semana 3: o Chefe A2 já apareceu
    @user = users(:viajante)
  end

  test "linha simples" do
    assert_equal "🥾 Léguas · +5,2 km em Região Alfa · Fase 2, km 0", line_for(5.24, days_ago: 1)
  end

  test "km da fase são os do mapa" do
    walk_on @user, 2, 24

    assert_includes line_for(4, days_ago: 1), "Fase 2, km 4"   # 28 km, 14 no mapa
  end

  test "km inteiro sai sem casa decimal" do
    assert_match(/\+8 km/, line_for(8, days_ago: 1))
  end

  test "carimbo quando passa do marco" do
    walk_on @user, 1, 5

    assert line_for(3, days_ago: 0).end_with?(" · Carimbo Marco A1")
  end

  test "chefe à vista entra na linha da caminhada seguinte" do
    travel_to Date.new(2030, 1, 20).noon
    keys_before = @user.journey.achievement_keys
    travel_to Date.new(2030, 1, 21).noon
    walk = walk_on(@user, 0, 2)

    line = Strava::GameLine.new(walk:, keys_before:, journey: @user.journey).to_s
    assert_includes line, "Chefe à vista: Chefe A2"
  end

  test "artigo da região se contrai" do
    { "A Trilha" => "na Trilha", "O Vale" => "no Vale", "As Dunas" => "nas Dunas", "Os Campos" => "nos Campos", "Serra Alta" => "em Serra Alta" }.each do |name, expected|
      assert_equal expected, Strava::GameLine.in_region(name)
    end
  end

  test "chefe derrotado" do
    assert_includes line_for(12, days_ago: 0), "Chefe derrotado: Chefe A2"
  end

  test "novo título" do
    line = nil
    (1..40).each do |i|
      keys_before = @user.journey.achievement_keys
      walk = walk_on(@user, i % 7, 5)
      line = Strava::GameLine.new(walk:, keys_before:, journey: @user.journey).to_s
      break if line.include?("Novo título")
    end

    assert_includes line, "Novo título: "
  end

  test "junta com a descrição" do
    assert_equal "L", Strava::GameLine.merge(nil, "L")
    assert_equal "L", Strava::GameLine.merge("  ", "L")
    assert_equal "Manhã boa\n\nL", Strava::GameLine.merge("Manhã boa\n", "L")
    assert_equal "Manhã boa\n🥾 Léguas · nova\nfim", Strava::GameLine.merge("Manhã boa\n🥾 Léguas · velha\nfim", "🥾 Léguas · nova")
  end

  private
    def line_for(km, days_ago:)
      keys_before = @user.journey.achievement_keys
      walk = walk_on(@user, days_ago, km)
      Strava::GameLine.new(walk:, keys_before:, journey: @user.journey).to_s
    end
end
