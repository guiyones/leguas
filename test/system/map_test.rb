require "application_system_test_case"

class MapTest < ApplicationSystemTestCase
  setup { play_test_world on: "2030-01-10" }

  test "tocar na bolinha da fase abre a janela com os detalhes e fecha no X" do
    user = users(:viajante)
    sign_in_as user
    visit map_url

    find("[data-world-phase=a2]").click

    within "dialog#fase-a2[open]" do
      assert_text "Fase A2"
      assert_text /Semana \d+/
      click_on "Fechar"
    end
    assert_no_selector "dialog[open]"
  end
end
