require "test_helper"

class WalksHelperTest < ActionView::TestCase
  include DatesHelper, StatHelper

  setup do
    @user = users(:viajante)
    play_test_world on: "2030-02-20"
  end

  test "o papel da caminhada por extenso, com os minutos que a semana pede" do
    week = World.current.weeks.first

    assert_equal "Longa da semana", walk_role_text(:long_walk, week)
    assert_equal "No dia seguinte", walk_role_text(:next_day_walk, week)
    assert_equal "Caminhada de 40 min", walk_role_text(:walks, week)
    assert_nil walk_role_text(nil, week)
  end

  test "o registro por extenso, para quem ouve Editar e Excluir" do
    assert_equal "a caminhada de 3,5 km de ter, 8/1", entry_name(walk_on(@user, BigDecimal("3.5"), on: Date.new(2030, 1, 8)))
    assert_equal "a escada de qua, 9/1", entry_name(climb_on(@user, 5, on: Date.new(2030, 1, 9)))
  end

  test "passos e observação só quando existem" do
    assert_equal "4.507 passos · Com chuva", entry_notes(Walk.new(steps: 4507, note: "Com chuva"))
    assert_equal "Prédio", entry_notes(StairSession.new(note: "Prédio"))
    assert_equal "", entry_notes(Walk.new(note: ""))
  end

  test "as outras são as de antes do começo ou, com alguma de depois, as de fora" do
    before = Walk.new(walked_on: Date.new(2030, 1, 6))
    after = StairSession.new(climbed_on: Date.new(2030, 3, 1))

    assert_equal "Antes de 7 de janeiro", other_walks_label([ before ], World.current)
    assert_equal "Fora da peregrinação", other_walks_label([ after, before ], World.current)
  end

  test "a última busca no Strava diz o dia e a hora" do
    travel_to Time.zone.local(2030, 2, 20, 12)

    assert_equal "Última busca hoje, às 11h40.", strava_search_line(Time.zone.local(2030, 2, 20, 11, 40))
    assert_equal "Última busca ontem, às 9h05.", strava_search_line(Time.zone.local(2030, 2, 19, 9, 5))
    assert_equal "Última busca em 5/2, às 0h10.", strava_search_line(Time.zone.local(2030, 2, 5, 0, 10))
    assert_equal "Nenhuma busca ainda.", strava_search_line(nil)
  end

  test "os km do treino e, com km na viagem, os das duas partes" do
    walk_on @user, 43, on: Date.new(2030, 1, 8)
    assert_equal [ "de 60 km de treino" ], pilgrimage_km_lines(@user.walk_history)

    walk_on @user, BigDecimal("4.5"), on: Date.new(2030, 2, 4)
    assert_equal [ "43 de 60 km de treino", "4,5 de 70 km de viagem" ], pilgrimage_km_lines(@user.reload.walk_history)
  end
end
