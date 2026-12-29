require "test_helper"

class Strava::SyncsControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-10"
    sign_in :viajante
    @user = users(:viajante)
    @fake = FakeStravaClient.new
    Strava::Client.test_double = @fake
  end

  teardown { Strava::Client.test_double = nil }

  test "sem conexão não faz nada" do
    post strava_sync_url, as: :json

    assert_response :no_content
    assert_empty @fake.calls
  end

  test "busca nova com caminhada manda visitar a tela de onde veio, com o aviso" do
    connect
    @fake.activities_list = [ activity(id: 1, km: 3) ]

    post strava_sync_url, as: :json, headers: { "HTTP_REFERER" => walks_url }

    assert_equal walks_url, response.parsed_body["visit"]
    assert_equal "1 caminhada nova do Strava.", flash[:notice]
  end

  test "sem referer a visita vai pro painel" do
    connect
    @fake.activities_list = [ activity(id: 1, km: 3) ]

    post strava_sync_url, as: :json

    assert_equal root_path, response.parsed_body["visit"]
  end

  test "caminhada que passa do marco manda pra celebração" do
    connect
    walk_on @user, 1, 5
    @fake.activities_list = [ activity(id: 1, km: 3) ]   # 8 km, 4 no mapa: Marco A1

    post strava_sync_url, as: :json, headers: { "HTTP_REFERER" => walks_url }

    assert_equal celebration_path, response.parsed_body["visit"]
    assert_equal "1 caminhada nova do Strava.", flash[:notice]
  end

  test "caminhada nova de antes do começo do jogo também atualiza a tela" do
    connect
    travel_to Date.new(2030, 1, 5).noon
    @fake.activities_list = [ activity(id: 1, km: 3) ]

    assert_no_difference -> { @user.reload.journey.total_km } do
      post strava_sync_url, as: :json, headers: { "HTTP_REFERER" => root_url }
    end

    assert_equal root_url, response.parsed_body["visit"]
    assert_equal "1 caminhada nova do Strava.", flash[:notice]
  end

  test "só ligar uma manual também atualiza a tela" do
    connect
    @user.walks.create!(km: 3, walked_on: Date.current)
    @fake.activities_list = [ activity(id: 1, km: 3) ]

    post strava_sync_url, as: :json, headers: { "HTTP_REFERER" => walks_url }

    assert_equal walks_url, response.parsed_body["visit"]
    assert_equal "Caminhada ligada ao Strava.", flash[:notice]
  end

  test "Buscar agora só ligando avisa que ligou" do
    connect
    @user.walks.create!(km: 3, walked_on: Date.current)
    @user.walks.create!(km: 2, walked_on: Date.current - 1)
    @fake.activities_list = [ activity(id: 1, km: 3), activity(id: 2, km: 2, date: Date.current - 1) ]

    post strava_sync_url, params: { force: 1 }

    assert_redirected_to root_path
    assert_equal "Caminhadas ligadas ao Strava.", flash[:notice]
  end

  test "caminhada de antes do começo do jogo tem o mesmo aviso" do
    connect
    travel_to Date.new(2030, 1, 5).noon
    @fake.activities_list = [ activity(id: 1, km: 3) ]

    post strava_sync_url, params: { force: 1 }

    assert_redirected_to root_path
    assert_equal "1 caminhada nova do Strava.", flash[:notice]
  end

  test "o aviso conta só as caminhadas novas, sem as ligadas, nos dois caminhos" do
    connect
    @user.walks.create!(km: 3, walked_on: Date.current)
    @fake.activities_list = [ activity(id: 1, km: 3), activity(id: 2, km: 1), activity(id: 3, km: 2, date: Date.current - 1) ]

    post strava_sync_url, as: :json
    assert_equal "2 caminhadas novas do Strava.", flash[:notice]

    @user.reload.walks.destroy_all
    @user.strava_ignored_activities.destroy_all
    @user.strava_connection.update!(synced_at: nil)
    @user.walks.create!(km: 3, walked_on: Date.current)

    post strava_sync_url, params: { force: 1 }
    assert_equal "2 caminhadas novas do Strava.", flash[:notice]
  end

  test "ligar que só cumpre um item da semana atualiza a tela" do
    connect
    @user.walks.create!(km: 3, walked_on: Date.current)
    @user.walks.create!(km: 3.3, walked_on: Date.current - 1)
    @fake.activities_list = [ activity(id: 1, km: 3).merge("moving_time" => 45 * 60) ]

    post strava_sync_url, as: :json, headers: { "HTTP_REFERER" => root_url }

    assert_equal root_url, response.parsed_body["visit"]
    assert_equal "Caminhada ligada ao Strava.", flash[:notice]
  end

  test "ligar que completa a semana manda pra celebração" do
    connect
    walk_on @user, 2, 3
    walk_on @user, 1, 2, minutes: 40
    walk_on @user, 0, 2
    @fake.activities_list = [ activity(id: 1, km: 2).merge("moving_time" => 45 * 60) ]

    post strava_sync_url, as: :json

    assert_equal celebration_path, response.parsed_body["visit"]
    assert_equal %w[ week:a2:1 ], @user.reload.pending_achievements.map(&:key)
  end

  test "nada novo" do
    connect

    post strava_sync_url, as: :json

    assert_response :success
    assert_equal({ "visit" => nil }, response.parsed_body)
  end

  test "Buscar agora sem nada novo" do
    connect

    post strava_sync_url, params: { force: 1 }

    assert_redirected_to root_path
    assert_equal "Nada novo no Strava.", flash[:notice]
  end

  test "Buscar agora logo depois de outra busca diz nada novo, não erro" do
    connection = connect
    connection.update!(synced_at: 2.seconds.ago)

    post strava_sync_url, params: { force: 1 }

    assert_equal "Nada novo no Strava.", flash[:notice]
    assert_nil flash[:alert]
    assert_empty @fake.calls
  end

  test "Buscar agora com erro do Strava avisa a falha, não nada novo" do
    connect
    @fake.fetch_error = Strava::Error.new

    post strava_sync_url, params: { force: 1 }

    assert_redirected_to root_path
    assert_equal "Não deu pra falar com o Strava agora.", flash[:alert]
    assert_nil flash[:notice]
  end

  test "Buscar agora com acesso recusado avisa que desconectou" do
    connect
    @fake.fetch_error = Strava::Unauthorized.new

    post strava_sync_url, params: { force: 1 }

    assert_redirected_to root_path
    assert_equal "O Strava recusou o acesso. Conecte de novo.", flash[:alert]
    assert_nil @user.reload.strava_connection
  end

  test "Buscar agora com caminhada volta pro painel com aviso" do
    connect
    @fake.activities_list = [ activity(id: 1, km: 3) ]

    post strava_sync_url, params: { force: 1 }

    assert_redirected_to root_path
    assert_equal "1 caminhada nova do Strava.", flash[:notice]
  end

  test "a celebração que veio da busca devolve ao painel" do
    connect
    walk_on @user, 1, 5
    @fake.activities_list = [ activity(id: 1, km: 3) ]

    post strava_sync_url, params: { force: 1 }
    assert_redirected_to celebration_path

    celebrate_all @user
    get celebration_url
    assert_redirected_to root_path
  end

  test "a celebração que veio da busca automática devolve ao painel" do
    connect
    walk_on @user, 1, 5
    @fake.activities_list = [ activity(id: 1, km: 3) ]

    post strava_sync_url, as: :json, headers: { "HTTP_REFERER" => root_url }
    celebrate_all @user

    get celebration_url
    assert_redirected_to root_path
  end

  test "a Semana mostra o gatilho só com busca vencida" do
    connection = connect

    get root_url
    assert_select "[data-controller=strava-sync]"

    connection.update!(synced_at: 1.minute.ago)
    get root_url
    assert_select "[data-controller=strava-sync]", count: 0
  end

  test "o Caminho e Caminhadas não buscam: quem busca é a Semana" do
    connect

    [ map_url, walks_url ].each do |url|
      get url
      assert_response :success
      assert_select "[data-controller=strava-sync]", count: 0
    end
  end

  private
    def connect
      @user.create_strava_connection!(athlete_id: 1, access_token: "tok", refresh_token: "ref",
                                      expires_at: 1.hour.from_now, scopes: "read,activity:read_all,activity:write")
    end

    def activity(id:, km:, date: Date.current)
      { "id" => id, "sport_type" => "Walk", "name" => "Caminhada", "distance" => km * 1000.0,
        "moving_time" => 2331, "total_elevation_gain" => 31.6,
        "start_date_local" => "#{date.iso8601}T07:10:00Z", "map" => { "summary_polyline" => "_p~iF~ps|U_ulLnnqC_mqNvxq`@" } }
    end
end
