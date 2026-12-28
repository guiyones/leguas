require "test_helper"

class MenusControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-10"
    sign_in :viajante
  end

  test "menu abre com a jornada, as rotas e o histórico" do
    get menu_url

    assert_response :success
    assert_select "a[href=?]", phase_path, text: "Começar jornada"
    assert_select "a[href=?]", routes_path, text: "Rotas"
    assert_select "a[href=?]", walks_path, text: "Histórico"
    assert_select "nav a", text: "Perfil", count: 0
    assert_select "nav[aria-label=?]", "Navegação principal", count: 0
  end

  test "com algo registrado a jornada continua" do
    walk_on users(:viajante), 1, 3

    get menu_url

    assert_select "a[href=?]", phase_path, text: "Continuar jornada"
  end

  test "o que foi registrado antes do começo do jogo não é jornada" do
    travel_to Date.new(2030, 1, 5).noon
    walk_on users(:viajante), 1, 3

    get menu_url

    assert_response :success
    assert_select "a[href=?]", phase_path, text: "Começar jornada"
  end

  test "o cartão do jogador abre o perfil" do
    get menu_url

    assert_select "a[href=?][data-testid=?]", edit_profile_path, "menu-card" do
      assert_select "p", text: /Tião · Nv 1/
    end
  end

  test "título da página" do
    get menu_url

    assert_select "title", "Menu · Léguas"
  end

  test "a região atual embaixo do logo" do
    get menu_url

    assert_select "header .eyebrow", text: "Região Alfa"
  end

  test "cartão com nível e fase atual" do
    get menu_url

    assert_select "*", text: /Fase A2/
    assert_select "*", text: %r{/ 20 km no mapa}
    assert_select "[data-testid=menu-card] img[alt=?][src*='art/avatar/portrait']", "Tião"
  end

  test "paisagem do pôr do sol na serra" do
    get menu_url

    assert_select "img[alt=''][src*='art/scenes/menu']:not([role])"
  end

  test "carrega Cinzel e Nunito" do
    get menu_url

    assert_select 'link[href*="Cinzel"][href*="Nunito"]'
    assert_select 'link[href*="Press+Start"]', count: 0
  end

  test "menu sem Strava mostra conectar" do
    get menu_url

    assert_select "[data-testid=strava] a[href=?]", new_strava_connection_path, text: "Conectar com Strava"
  end

  test "menu com Strava mostra o estado" do
    users(:viajante).create_strava_connection!(athlete_id: 1, access_token: "t", refresh_token: "r", expires_at: 1.hour.from_now,
                                               scopes: "read,activity:read_all,activity:write")

    get menu_url

    assert_select "[data-testid=strava]" do
      assert_select "*", text: /Strava conectado/
      assert_select "*", text: /ainda não buscou/
      assert_select "button", text: "Buscar agora"
      assert_select "label", text: /Escrever no Strava/
      assert_select "button", text: "Desconectar Strava"
    end
  end
end
