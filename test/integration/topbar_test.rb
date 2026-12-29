require "test_helper"

# O topo do Rumo, igual em toda tela, e o caminho até as telas que ele não lista.
class TopbarTest < ActionDispatch::IntegrationTest
  MENU = { "Semana" => "/", "Caminho" => "/map", "Credencial" => "/credential", "Caminhadas" => "/walks" }.freeze

  # Cada tela e o item do menu que ela marca.
  EXACT = { "/" => "Semana", "/map" => "Caminho", "/credential" => "Credencial", "/walks" => "Caminhadas" }.freeze
  GROUPED = {
    "/walks/new" => "Caminhadas", "/stair_sessions/new" => "Caminhadas", "/routes" => "Caminhadas", "/routes/new" => "Caminhadas",
    "/walks?others=1" => "Caminhadas"
  }.freeze

  setup do
    travel_to Date.new(2027, 1, 6).noon
    @user = users(:viajante)
  end

  EXACT.merge(GROUPED).each do |path, section|
    test "#{path} tem um só topo, com #{section} marcado no menu" do
      open_signed_in path

      assert_topbar
      current = EXACT.key?(path) ? "page" : "true"
      assert_equal [ [ section, current ] ], css_select(".topbar a[aria-current]").map { [ it.text, it["aria-current"] ] }
      assert_select "title", /\A.+ · Rumo\z/
      assert_no_match(/léguas/i, css_select("title, header.topbar, h1").text)
      assert_old_name_gone
    end
  end

  test "as telas de editar também ficam em Caminhadas" do
    walk = walk_on(@user, 5, on: Date.new(2027, 1, 5))
    route = @user.routes.create!(name: "Volta", km: 3)
    stair = climb_on(@user, 10, on: Date.new(2027, 1, 5))

    [ edit_walk_path(walk), edit_route_path(route), edit_stair_session_path(stair) ].each do |path|
      open_signed_in path

      assert_topbar
      assert_select "nav a[aria-current=true]", { text: "Caminhadas", count: 1 }, path
      assert_old_name_gone
    end
  end

  test "formulário recusado continua com o topo e o menu" do
    open_signed_in "/walks/new"

    post walks_url, params: { walk: { km: "", walked_on: Date.current.iso8601 } }
    assert_response :unprocessable_entity
    assert_topbar
    assert_select "nav a[aria-current=true]", text: "Caminhadas"

    patch profile_url, params: { user: { name: "" } }
    assert_response :unprocessable_entity
    assert_topbar
  end

  test "a festa mostra só a marca, com o nome da rota" do
    walk_on @user, 100, on: Date.new(2027, 1, 5)
    sign_in @user
    get celebration_url

    assert_response :success
    assert_select "header.topbar", 1
    assert_select ".topbar__name", text: "Rumo"
    assert_select ".topbar__pilgrimage", text: "Caminho da Fé, 2027"
    assert_select ".topbar nav, .topbar a, .topbar button, [data-testid=departure]", 0
    assert_old_name_gone
  end

  test "entrar e pedir o código mostram só a marca" do
    get new_session_url
    assert_brand_only
    assert_select "h1", text: "Entrar"

    post auth_tokens_url, params: { email_address: @user.email_address }
    get new_auth_tokens_validations_url
    assert_brand_only
  end

  test "o primeiro acesso mostra só a marca, também quando o formulário volta com erro" do
    sign_in :novato
    get new_traveler_url
    assert_brand_only

    post traveler_url, params: { user: { name: "A" * 21 } }
    assert_response :unprocessable_entity
    assert_brand_only
  end

  test "conta os dias para a largada até a véspera" do
    open_signed_in "/map"
    assert_departure "Faltam 116 dias para a largada"

    travel_to Date.new(2027, 5, 1).noon
    open_signed_in "/map"
    assert_departure "Falta 1 dia para a largada"

    [ Date.new(2027, 5, 2), Date.new(2027, 6, 1) ].each do |date|
      travel_to date.noon
      open_signed_in "/map"
      assert_select "[data-testid=departure]", 0
    end
  end

  test "a partir do dia seguinte ao último, sem próxima, o topo diz que a peregrinação terminou" do
    travel_to Date.new(2027, 5, 7).noon
    open_signed_in "/map"
    assert_select ".topbar", text: /terminada/, count: 0

    travel_to Date.new(2027, 5, 8).noon
    EXACT.each_key do |path|
      open_signed_in path
      assert_topbar
      assert_select ".topbar__side p", { text: "Peregrinação terminada", count: 1 }, path
      assert_select ".topbar__side a", text: "Conectar com Strava"
    end
  end

  test "com próxima, o topo mostra a nova" do
    play_two_test_worlds on: "2030-04-20"
    open_signed_in "/map"

    assert_select ".topbar__pilgrimage", text: "Caminho Gama, 2030"
    assert_select "[data-testid=departure]", text: "Faltam 9 dias para a largada"
    assert_select ".topbar", text: /terminada/, count: 0
  end

  test "sem Strava ligado o topo oferece conectar" do
    open_signed_in "/walks"

    assert_select ".topbar" do
      assert_select "a[href=?]", new_strava_connection_path, text: "Conectar com Strava"
      assert_select "button", 0
    end
  end

  test "com Strava ligado o topo busca, e diz quando foi a última busca" do
    connect_strava synced_at: 4.minutes.ago
    open_signed_in "/walks"

    assert_select ".topbar" do
      assert_select "form[action=?][method=post] input[name=force][value='1']", strava_sync_path
      assert_select "button[title=?]", "Última busca no Strava: há 4 minutos", text: "Buscar no Strava"
      assert_select "a[href=?]", new_strava_connection_path, count: 0
    end
  end

  test "num mundo sem peregrinação nem viagem o topo fica sem o nome e sem a contagem" do
    with_world World.new([ world_data("01_alpha").merge("starts_on" => Date.new(2027, 1, 4)) ]) do
      open_signed_in "/walks"

      assert_select ".topbar__brand", text: "Rumo"
      assert_select ".topbar__pilgrimage", 0
      assert_select "[data-testid=departure]", 0
    end
  end

  test "as telas fora do menu continuam alcançáveis" do
    open_signed_in walks_path

    { "Registrar caminhada" => new_walk_path, "Registrar escada" => new_stair_session_path, "Rotas salvas" => routes_path }.each do |name, path|
      assert_select "main a[href=?]", path, text: name, count: 1
    end
  end

  test "os endereços do Menu e do Perfil levam a Caminhadas" do
    sign_in @user

    %w[ /menu /profile/edit ].each do |path|
      get path
      assert_redirected_to "/walks"
    end
  end

  private
    def open_signed_in(path)
      sign_in @user
      celebrate_all @user
      get path
      assert_response :success, path
    end

    def connect_strava(synced_at:)
      @user.create_strava_connection!(athlete_id: 1, access_token: "t", refresh_token: "r", expires_at: 1.hour.from_now,
        scopes: "read,activity:read_all,activity:write", synced_at: synced_at)
    end

    def assert_topbar
      assert_select "header.topbar", 1
      assert_select ".topbar__name", text: "Rumo"
      assert_select ".topbar__pilgrimage", text: "Caminho da Fé, 2027"
      assert_equal MENU.to_a, css_select(".topbar nav a").map { [ it.text, it["href"] ] }
      assert_select "nav.nav", 0
    end

    def assert_brand_only
      assert_select "header.topbar", 1
      assert_select ".topbar__name", text: "Rumo"
      assert_select ".topbar__pilgrimage", 0
      assert_select ".topbar nav", 0
      assert_select ".topbar a, .topbar button", 0
      assert_select "[data-testid=departure]", 0
      assert_old_name_gone
    end

    # No corpo inteiro, inclusive em title, aria-label e alt.
    def assert_old_name_gone
      assert_no_match(/léguas/i, response.body)
    end

    def assert_departure(text)
      assert_select "[data-testid=departure]", text: text
    end
end
