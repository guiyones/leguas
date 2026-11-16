require "test_helper"

class Walks::SeparationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in :viajante
    @user = users(:viajante)
    @user.create_strava_connection!(athlete_id: 1, access_token: "tok", refresh_token: "ref",
                                    expires_at: 1.hour.from_now, scopes: "read,activity:read_all,activity:write")
    @manual = @user.walks.create!(km: 4, walked_on: Date.current, strava_activity_id: 5, trace: [ [ 0, 0 ], [ 1, 1 ] ])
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
    assert_equal 4, @user.walks.find_by!(strava_activity_id: 5).km
    assert_equal "Caminhadas separadas.", flash[:notice]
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

    post walk_separation_url(@manual)

    assert_redirected_to edit_walk_url(@manual)
    assert_equal 5, @manual.reload.strava_activity_id
    assert_equal "Não deu pra falar com o Strava agora.", flash[:alert]
  end

  private
    def activity(date)
      { "id" => 5, "sport_type" => "Walk", "name" => "Caminhada", "distance" => 4000.0, "moving_time" => 2331,
        "total_elevation_gain" => 31.6, "start_date_local" => "#{date.iso8601}T07:10:00Z",
        "map" => { "summary_polyline" => "_p~iF~ps|U_ulLnnqC_mqNvxq`@" } }
    end
end
