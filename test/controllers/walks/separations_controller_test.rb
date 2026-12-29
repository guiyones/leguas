require "test_helper"

class Walks::SeparationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in :viajante
    @user = users(:viajante)
    @user.create_strava_connection!(athlete_id: 1, access_token: "tok", refresh_token: "ref",
                                    expires_at: 1.hour.from_now, scopes: "read,activity:read_all,activity:write")
    @manual = @user.walks.create!(km: 4, walked_on: Date.current, strava_activity_id: 5, strava_linked: true, trace: [ [ 0, 0 ], [ 1, 1 ] ])
  end

  teardown { Strava::Client.test_double = nil }

  test "separar cria a caminhada do Strava e solta a manual" do
    Strava::Client.test_double = FakeStravaClient.new(details: { 5 => activity(Date.current) })

    assert_difference -> { @user.walks.count }, 1 do
      post walk_separation_url(@manual)
    end

    @manual.reload
    assert_nil @manual.strava_activity_id
    assert_nil @manual.trace
    assert_not @manual.strava_linked?
    assert_equal 4, @user.walks.find_by!(strava_activity_id: 5).km
    assert_equal "Caminhadas separadas.", flash[:notice]
  end

  test "separar devolve a manual sem o tempo e a subida que vieram do Strava" do
    @manual.update!(duration_s: 2331, elevation_gain_m: 32)
    Strava::Client.test_double = FakeStravaClient.new(details: { 5 => activity(Date.current) })

    post walk_separation_url(@manual)

    assert_nil @manual.reload.duration_s
    assert_nil @manual.elevation_gain_m
    imported = @user.walks.find_by!(strava_activity_id: 5)
    assert_equal [ 2331, 32 ], [ imported.duration_s, imported.elevation_gain_m ]
  end

  test "separar mantém o tempo e a subida digitados à mão" do
    @manual.update!(duration_s: 3000, elevation_gain_m: 50)
    Strava::Client.test_double = FakeStravaClient.new(details: { 5 => activity(Date.current) })

    post walk_separation_url(@manual)

    assert_equal [ 3000, 50 ], [ @manual.reload.duration_s, @manual.elevation_gain_m ]
  end

  test "fora da peregrinação, separar volta às Outras caminhadas" do
    travel_to World.current.starts_on.noon - 1.day
    @manual.update_column(:walked_on, Date.current)
    Strava::Client.test_double = FakeStravaClient.new(details: { 5 => activity(Date.current) })

    post walk_separation_url(@manual)

    assert_redirected_to walks_url(others: 1)
  end

  test "dentro da peregrinação, separar volta a Caminhadas" do
    travel_to World.current.starts_on.noon + 1.day
    @manual.update_column(:walked_on, Date.current)
    Strava::Client.test_double = FakeStravaClient.new(details: { 5 => activity(Date.current) })

    post walk_separation_url(@manual)

    assert_redirected_to walks_url
  end

  test "separar com atividade velha não desfaz nada" do
    Strava::Client.test_double = FakeStravaClient.new(details: { 5 => activity(Date.current - 10) })

    assert_no_difference -> { @user.walks.count } do
      post walk_separation_url(@manual)
    end

    assert_redirected_to edit_walk_url(@manual)
    assert_equal 5, @manual.reload.strava_activity_id
    assert_not_nil @manual.trace
    assert_match(/\ANão deu pra separar/, flash[:alert])
  end

  test "erro do Strava não desfaz nada" do
    Strava::Client.test_double = FakeStravaClient.new(fetch_error: Strava::Error.new("fora do ar"))

    log = capture_log { post walk_separation_url(@manual) }

    assert_redirected_to edit_walk_url(@manual)
    assert_equal 5, @manual.reload.strava_activity_id
    assert_equal "Não deu pra falar com o Strava agora.", flash[:alert]
    assert_match "Strava: separação falhou (Strava::Error: fora do ar)", log
  end

  test "separar com o acesso recusado apaga a conexão e pede para conectar de novo" do
    Strava::Client.test_double = FakeStravaClient.new(fetch_error: Strava::Unauthorized.new("recusado"))

    log = capture_log { post walk_separation_url(@manual) }

    assert_redirected_to edit_walk_url(@manual)
    assert_equal "O Strava recusou o acesso. Conecte de novo.", flash[:alert]
    assert_nil @user.reload.strava_connection
    assert_equal 5, @manual.reload.strava_activity_id
    assert_match "Strava: separação falhou (Strava::Unauthorized: recusado)", log
  end

  test "caminhada só importada não separa e não duplica" do
    imported = @user.walks.create!(km: 6, walked_on: Date.current - 1, strava_activity_id: 8)
    Strava::Client.test_double = FakeStravaClient.new(details: { 8 => activity(Date.current - 1) })

    assert_no_difference -> { @user.walks.count } do
      post walk_separation_url(imported)
    end

    assert_redirected_to edit_walk_url(imported)
    assert_equal 8, imported.reload.strava_activity_id
  end

  test "a tela de edição só mostra o botão em caminhada ligada" do
    imported = @user.walks.create!(km: 6, walked_on: Date.current - 1, strava_activity_id: 8)

    get edit_walk_url(@manual)
    assert_select "button", text: "Não é esta caminhada"

    get edit_walk_url(imported)
    assert_select "button", text: "Não é esta caminhada", count: 0
  end

  test "separar sem conexão pede para conectar" do
    @user.strava_connection.destroy

    post walk_separation_url(@manual)

    assert_equal "Conecte o Strava para separar.", flash[:alert]
    assert_equal 5, @manual.reload.strava_activity_id
  end

  test "separar com erro de validação usa o nome em português" do
    Strava::Client.test_double = FakeStravaClient.new(details: { 5 => activity(Date.current - 10) })

    post walk_separation_url(@manual)

    assert_match(/Data/, flash[:alert])
    assert_no_match(/Walked on/, flash[:alert])
  end

  test "caminhada do Strava trava km e tempo sem alvos da rota" do
    @user.routes.create!(name: "Volta", km: 3, duration_s: 1800)

    get edit_walk_url(@manual)

    assert_select "input[readonly][data-route-select-target]", count: 0
  end

  private
    def activity(date)
      { "id" => 5, "sport_type" => "Walk", "name" => "Caminhada", "distance" => 4000.0, "moving_time" => 2331,
        "total_elevation_gain" => 31.6, "start_date_local" => "#{date.iso8601}T07:10:00Z",
        "map" => { "summary_polyline" => "_p~iF~ps|U_ulLnnqC_mqNvxq`@" } }
    end
end
