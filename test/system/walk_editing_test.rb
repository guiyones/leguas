require "application_system_test_case"

class WalkEditingTest < ApplicationSystemTestCase
  test "edita a observação de uma caminhada de 10 dias atrás" do
    play_test_world on: "2030-01-10"
    user = users(:viajante)
    walk = user.walks.create!(km: 3, walked_on: Date.current)

    sign_in_as user

    travel 10.days
    visit edit_walk_url(walk)
    fill_in "Observação (opcional)", with: "Com chuva"
    click_on "Salvar"

    assert_text "Caminhada atualizada."
    assert_equal "Com chuva", walk.reload.note
  end
end
