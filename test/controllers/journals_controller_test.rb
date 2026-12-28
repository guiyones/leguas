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

  test "carimbos alcançados com nome e história" do
    log_walks users(:viajante), 8

    get journal_url

    assert_select "summary", text: /Marco A1/ do
      assert_select "img[alt=''][src*='art/stamps/a1_mark']:not([role])"
    end
    assert_select "details", text: /História do marco A1/
  end

  test "marcos não alcançados com ? e nome, sem carimbo nem história" do
    log_walks users(:viajante), 10

    get journal_url

    assert_select ".stamp-unknown", 2
    assert_select ".stamp-slot", text: /Marco ainda não alcançado,\s+Marco A2\s+Fase A2, km 5 no mapa/     # na fase de hoje
    assert_select ".stamp-slot", text: /Marco ainda não alcançado,\s+Marco B2\s+Fase B2, km 10 no mapa/    # fase por vir
    assert_select "img[src*='art/stamps/a2_mark'], img[src*='art/stamps/b2_mark']", 0
    assert_no_match "História do marco A2", response.body
    assert_no_match "História do marco B2", response.body
  end

  test "marco pulado numa fase que já passou mostra o nome, a fase e o km" do
    travel_to Date.new(2030, 2, 5).noon

    get journal_url

    assert_select ".stamp-unknown", 3
    assert_select ".stamp-slot", text: /Marco A1\s+Fase A1, km 4 no mapa/
    assert_select ".stamp-slot", text: /Marco A2\s+Fase A2, km 5 no mapa/
  end

  test "título da página" do
    get journal_url

    assert_select "title", "Diário · Léguas"
  end

  test "aba e menu levam ao diário" do
    get journal_url
    assert_select "nav[aria-label=?] a.nav-tab--active[href=?]", "Navegação principal", journal_path, text: "Diário"

    get menu_url
    assert_select "a[href=?]", journal_path, text: "Diário"
  end
end
