require "application_system_test_case"

class MapTest < ApplicationSystemTestCase
  test "tocar na bolinha da fase abre a janela com os detalhes e fecha no X" do
    user = users(:viajante)
    sign_in_as user
    visit map_url

    find("[data-world-phase=a_subida]").click

    within "dialog#fase-a_subida[open]" do
      assert_text "A Subida"
      assert_text /Semana \d+/
      click_on "Fechar"
    end
    assert_no_selector "dialog[open]"
  end
end
