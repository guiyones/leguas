require "application_system_test_case"

class JourneyFlowTest < ApplicationSystemTestCase
  test "novo viajante entra, caminha 24 km e ganha o primeiro carimbo" do
    play_test_world on: "2030-01-10"   # semana 1 da Região Alfa: 2 km andados valem 1 km no mapa

    visit root_url
    fill_in "Email", with: "estreante@leguas.test"
    click_on "Receber código"

    assert_text "CÓDIGO"
    fill_in "Código de 6 dígitos", with: User.find_by(email_address: "estreante@leguas.test").auth_tokens.last.code
    click_on "Entrar"

    assert_text "Qual o seu nome, viajante?"
    fill_in "Seu nome de viajante", with: "Nina"
    click_on "Próximo"
    find("label", text: "5 km").click
    click_on "Começar jornada"

    assert_text "Boa jornada, Nina!"
    assert_selector "[data-testid=dashboard]", text: /Semana 1 de 4/i
    click_on "Caminho"
    assert_selector ".place", text: /Marco A1.*Próxima parada\. Faltam 8 km/m

    click_on "Caminhadas"
    click_on "Registrar caminhada"
    fill_in "Quantos km?", with: "24"
    click_on "Registrar caminhada"

    assert_text "Você chegou a Marco A1"
    assert_no_text "Caminhada registrada."
    click_on "Continuar"

    assert_text "Caminhada registrada."

    assert_selector "[data-testid=dashboard]"
    assert_selector "[data-testid=next-stop]", text: /Marco A2.*Faltam 6 km/m
  end

  test "o ensaio cumprido e a cidade dão uma festa só, que não volta" do
    play_test_world on: "2030-01-22"   # semana 3: o ensaio A2 já vale
    user = users(:viajante)
    walk_on user, 1, 4
    sign_in_as user

    visit new_walk_url
    fill_in "Quantos km?", with: "12"
    click_on "Registrar caminhada"

    assert_text "Duas conquistas de uma vez"
    assert_text "Insígnia A2"
    assert_text "Marco A1"
    click_on "Continuar"

    assert_selector "[data-testid=dashboard]"
    assert_selector "[data-testid=rehearsals]", text: "Cumprido em 22/1."
    page.go_back
    page.refresh
    assert_selector "[data-testid=dashboard]"
  end
end
