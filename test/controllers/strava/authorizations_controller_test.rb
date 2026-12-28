require "test_helper"

class Strava::AuthorizationsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  SCOPE = "read,activity:read_all,activity:write"

  setup do
    sign_in :viajante
    @user = users(:viajante)
    @fake = FakeStravaClient.new
    Strava::Client.test_double = @fake
  end

  teardown { Strava::Client.test_double = nil }

  test "conectar redireciona pro Strava com state" do
    get new_strava_connection_url

    assert_redirected_to %r{\Ahttps://www\.strava\.com/oauth/authorize}
    assert session[:strava_state].present?
  end

  test "retorno com state certo conecta, importa e avisa" do
    @user.walks.create!(km: 3.5, walked_on: Date.current - 1)
    @fake.activities_list = [ activity(10, 3.55, Date.current - 1), activity(11, 5, Date.current - 2) ]

    get new_strava_connection_url
    get strava_authorization_url(code: "c", state: session[:strava_state], scope: SCOPE)

    assert_redirected_to root_path
    assert_equal "1 caminhada ligada ao Strava, 1 importada", flash[:notice]
    assert @user.reload.strava_connection
  end

  test "só importadas omite as ligadas" do
    @fake.activities_list = [ activity(11, 5, Date.current - 2) ]

    get new_strava_connection_url
    get strava_authorization_url(code: "c", state: session[:strava_state], scope: SCOPE)

    assert_equal "1 caminhada importada do Strava", flash[:notice]
  end

  test "só ligadas omite as importadas" do
    @user.walks.create!(km: 3.5, walked_on: Date.current - 1)
    @fake.activities_list = [ activity(10, 3.55, Date.current - 1) ]

    get new_strava_connection_url
    get strava_authorization_url(code: "c", state: session[:strava_state], scope: SCOPE)

    assert_equal "1 caminhada ligada ao Strava", flash[:notice]
  end

  test "sem nada novo só avisa que conectou" do
    get new_strava_connection_url
    get strava_authorization_url(code: "c", state: session[:strava_state], scope: SCOPE)

    assert_equal "Strava conectado.", flash[:notice]
    assert @user.reload.strava_connection
  end

  test "conectar com caminhada que dá comemoração passa por ela e volta ao painel" do
    play_test_world on: "2030-01-10"
    sign_in :viajante
    @fake.activities_list = [ activity(11, 8, Date.current - 1) ]   # km 4 no mapa: Marco A1

    get new_strava_connection_url
    get strava_authorization_url(code: "c", state: session[:strava_state], scope: SCOPE)
    assert_redirected_to celebration_path
    assert_equal "1 caminhada importada do Strava", flash[:notice]

    celebrate_all @user
    get celebration_url
    assert_redirected_to root_path
  end

  test "state errado não conecta" do
    get new_strava_connection_url
    get strava_authorization_url(code: "c", state: "outro", scope: SCOPE)

    assert_redirected_to root_path
    assert_equal "Não deu pra conectar com o Strava.", flash[:alert]
    assert_nil @user.reload.strava_connection
  end

  test "state em branco não conecta e limpa o state da sessão" do
    get new_strava_connection_url
    get strava_authorization_url(code: "c", state: "", scope: SCOPE)

    assert_equal "Não deu pra conectar com o Strava.", flash[:alert]
    assert_nil session[:strava_state]
    assert_nil @user.reload.strava_connection
  end

  test "código recusado pelo Strava não conecta" do
    @fake.exchange_error = Strava::Error.new
    get new_strava_connection_url
    get strava_authorization_url(code: "velho", state: session[:strava_state], scope: SCOPE)

    assert_redirected_to root_path
    assert_equal "Não deu pra conectar com o Strava.", flash[:alert]
    assert_nil @user.reload.strava_connection
  end

  test "erro do Strava não conecta" do
    get new_strava_connection_url
    get strava_authorization_url(error: "access_denied", state: session[:strava_state])

    assert_equal "Não deu pra conectar com o Strava.", flash[:alert]
    assert_nil @user.reload.strava_connection
  end

  test "sem activity:read_all não conecta" do
    get new_strava_connection_url
    get strava_authorization_url(code: "c", state: session[:strava_state], scope: "read,activity:write")

    assert_redirected_to root_path
    assert_equal "O Léguas precisa ler suas atividades.", flash[:alert]
    assert_nil @user.reload.strava_connection
  end

  private
    def activity(id, km, date)
      { "id" => id, "sport_type" => "Walk", "name" => "Caminhada", "distance" => km * 1000.0,
        "moving_time" => 2331, "total_elevation_gain" => 31.6,
        "start_date_local" => "#{date.iso8601}T07:10:00Z", "map" => { "summary_polyline" => "_p~iF~ps|U_ulLnnqC_mqNvxq`@" } }
    end
end
