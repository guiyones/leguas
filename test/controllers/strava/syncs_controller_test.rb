require "test_helper"

class Strava::SyncsControllerTest < ActionDispatch::IntegrationTest
  setup do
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

  test "busca nova com caminhada manda visitar a fase com aviso de XP" do
    connect
    @fake.activities_list = [ activity(id: 1, km: 3) ]

    post strava_sync_url, as: :json, headers: { "HTTP_REFERER" => phase_url }

    assert_equal phase_url, response.parsed_body["visit"]
    assert_match(/\A\+/, flash[:notice])
  end

  test "sem referer a visita vai pra fase" do
    connect
    @fake.activities_list = [ activity(id: 1, km: 3) ]

    post strava_sync_url, as: :json

    assert_equal phase_path, response.parsed_body["visit"]
  end

  test "caminhada que passa do marco manda pra celebração" do
    connect
    walk_on @user, 1, 14
    @fake.activities_list = [ activity(id: 1, km: 8) ]   # km 22: Ponta das Areias

    post strava_sync_url, as: :json, headers: { "HTTP_REFERER" => phase_url }

    assert_equal celebration_path, response.parsed_body["visit"]
    assert_match(/\A\+/, flash[:notice])
  end

  test "só ligar uma manual não recarrega nem mostra XP" do
    connect
    @user.walks.create!(km: 3, walked_on: Date.current)
    @fake.activities_list = [ activity(id: 1, km: 3) ]

    post strava_sync_url, as: :json, headers: { "HTTP_REFERER" => phase_url }

    assert_equal({ "visit" => nil }, response.parsed_body)
    assert_equal "Caminhada ligada ao Strava.", flash[:notice]
  end

  test "Buscar agora só ligando avisa sem XP" do
    connect
    @user.walks.create!(km: 3, walked_on: Date.current)
    @user.walks.create!(km: 5, walked_on: Date.current - 1)
    @fake.activities_list = [ activity(id: 1, km: 3), activity(id: 2, km: 5, date: Date.current - 1) ]

    post strava_sync_url, params: { force: 1 }

    assert_redirected_to menu_path
    assert_equal "Caminhadas ligadas ao Strava.", flash[:notice]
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

    assert_redirected_to menu_path
    assert_equal "Nada novo no Strava.", flash[:notice]
  end

  test "Buscar agora com caminhada volta pro menu com aviso" do
    connect
    @fake.activities_list = [ activity(id: 1, km: 3) ]

    post strava_sync_url, params: { force: 1 }

    assert_redirected_to menu_path
    assert_match(/\A\+/, flash[:notice])
  end

  test "Fase mostra o gatilho só com busca vencida" do
    connection = connect

    get phase_url
    assert_select "[data-controller=strava-sync]"

    connection.update!(synced_at: 1.minute.ago)
    get phase_url
    assert_select "[data-controller=strava-sync]", count: 0
  end

  test "Menu mostra o gatilho só com busca vencida" do
    connection = connect

    get menu_url
    assert_select "[data-controller=strava-sync]"

    connection.update!(synced_at: 1.minute.ago)
    get menu_url
    assert_select "[data-controller=strava-sync]", count: 0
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
