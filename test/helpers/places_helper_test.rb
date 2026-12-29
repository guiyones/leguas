require "test_helper"

class PlacesHelperTest < ActionView::TestCase
  include DatesHelper, StatHelper

  setup { @user = users(:viajante) }

  # No mundo pequeno: 2 km andados valem 1 no mapa, e o Marco A1 fica no km 4.
  test "o que falta até a próxima parada, no singular abaixo de 2 km" do
    play_test_world on: "2030-01-10"
    assert_equal "Faltam 8 km", next_stop_line(journey)

    walk_on @user, 6.5, on: Date.new(2030, 1, 8)
    assert_equal "Falta 1,5 km", next_stop_line(journey)
  end

  test "faltando menos de 50 m, não diz que faltam 0 km" do
    play_test_world on: "2030-01-10"
    walk_on @user, 7.96, on: Date.new(2030, 1, 8)

    assert_equal "Falta 0,1 km", next_stop_line(journey)
  end

  test "treino completo antes da largada: diz quando a viagem começa" do
    play_test_world on: "2030-01-16"
    walk_on @user, 60, on: Date.new(2030, 1, 8)

    assert_equal "A viagem começa em 4/2", next_stop_line(journey)
  end

  test "com a rota completa não falta nada" do
    play_test_world on: "2030-01-10"
    travel_whole_world @user

    assert_nil next_stop_line(journey)
  end

  private
    def journey = User::Journey.new(@user.reload, world: World.current)
end
