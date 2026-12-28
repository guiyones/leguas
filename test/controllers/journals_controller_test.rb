require "test_helper"

class JournalsControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-10"
    sign_in :viajante
  end

  test "números da jornada" do
    log_walks users(:viajante), 5, 3

    get journal_url

    assert_response :success
    assert_select "[data-stat=km] .stat__value", "8"
    assert_select "[data-stat=leagues] .stat__value", "1"
    assert_select "[data-stat=missions] .stat__value", "2"
    assert_select "[data-stat=missions]", text: /bônus do dia/
  end

  test "caminhadas de antes do começo não entram nos números" do
    walk_on users(:viajante), 5, on: Date.new(2030, 1, 6)
    walk_on users(:viajante), 4, on: Date.new(2030, 1, 7)

    get journal_url

    assert_select "[data-stat=km] .stat__value", "4"
    assert_select "[data-stat=missions] .stat__value", "1"
  end

  test "sem semana completa não há seção de selos" do
    get journal_url

    assert_select "[data-testid=weeks]", 0
    assert_select "*", text: /Trechos completos/, count: 0
  end

  test "carimbos alcançados com nome e história" do
    log_walks users(:viajante), 8

    get journal_url

    assert_select "summary", text: /Marco A1/ do
      assert_select "img[alt=''][src*='art/stamps/a1_mark']:not([role])"
    end
    assert_select "details", text: /História do marco A1/
  end

  test "marcos não alcançados como ?, sem nome" do
    log_walks users(:viajante), 10

    get journal_url

    assert_select ".stamp-unknown", 2
    assert_select "*", text: /Fase A2, km 5 no mapa/     # Marco A2, na fase de hoje
    assert_select "*", text: /Fase B2, km 10 no mapa/    # Marco B2, fase por vir
    assert_no_match "Marco A2", response.body
    assert_no_match "Marco B2", response.body
  end

  test "marco pulado numa fase que já passou mostra a fase e o km" do
    travel_to Date.new(2030, 2, 5).noon

    get journal_url

    assert_select ".stamp-unknown", 3
    assert_select "*", text: /Fase A1, km 4 no mapa/
    assert_select "*", text: /Fase A2, km 5 no mapa/
  end

  test "título da página" do
    get journal_url

    assert_select "title", "Diário · Léguas"
  end

  test "aba e menu levam ao diário" do
    get journal_url
    assert_select "nav[aria-label=?] a.nav-tab--active[href=?]", "Navegação principal", journal_path, text: "Diário"

    get root_url
    assert_select "a[href=?]", journal_path, text: "Diário"
  end
end
