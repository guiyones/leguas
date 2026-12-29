require "application_system_test_case"

class MapTest < ApplicationSystemTestCase
  teardown { reset_viewport }

  test "tocar na bolinha da fase abre a janela com os detalhes e fecha no X" do
    play_test_world on: "2030-01-10"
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

  [ [ 1366, 768 ], [ 1920, 1080 ] ].each do |width, height|
    test "em #{width}x#{height} a cidade abre a história e as dicas, uma por vez, sem rolagem horizontal" do
      open_real_map width, height
      assert_no_text "Onde dormir"

      place("Luminosa").find("summary").click
      within(place("Luminosa")) { assert_text "Indicação de quem fez o caminho" }
      assert_no_horizontal_scroll

      place("Campista").find("summary").click
      within(place("Campista")) { assert_text "Onde dormir" }
      within(place("Luminosa")) { assert_no_text "Indicação de quem fez o caminho" }
      assert_no_horizontal_scroll
    end
  end

  test "a primeira frase do próximo marco some quando a história abre, também pelo teclado" do
    open_real_map 1366, 768

    within place("Andradas") do
      assert_selector ".place__teaser"
      find("summary").send_keys :enter
      assert_selector ".place__story", text: "parapentes"
      assert_no_selector ".place__teaser"
    end
  end

  private
    def place(name) = find("[data-place='#{name}']")

    def open_real_map(width, height)
      travel_to Date.new(2027, 1, 6).noon
      sign_in_as users(:viajante)
      resize_viewport width, height
      visit map_url
    end
end
