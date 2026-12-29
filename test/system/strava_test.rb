require "application_system_test_case"

class StravaTest < ApplicationSystemTestCase
  setup { play_test_world on: "2030-01-10" }
  teardown { Strava::Client.test_double = nil }

  test "abrir o painel importa e mostra a celebração" do
    user = users(:viajante)
    sign_in_as user

    user.create_strava_connection!(athlete_id: 1, access_token: "tok", refresh_token: "ref", synced_at: nil,
                                   expires_at: 1.hour.from_now, scopes: "read,activity:read_all,activity:write")
    Strava::Client.test_double = FakeStravaClient.new(activities_list: [
      { "id" => 1, "sport_type" => "Walk", "name" => "Caminhada", "distance" => 22_000.0,
        "moving_time" => 13_200, "total_elevation_gain" => 40.0,
        "start_date_local" => "#{Date.current.iso8601}T07:10:00Z", "map" => { "summary_polyline" => "" } }
    ])

    visit root_url

    assert_text "Você chegou a Marco A1"
  end

  test "ligar uma caminhada que já estava aqui atualiza a Semana sozinha, uma vez só" do
    user = users(:viajante)
    sign_in_as user
    user.walks.create!(km: 3, walked_on: Date.current)
    user.walks.create!(km: 3.3, walked_on: Date.current - 1)

    visit root_url
    assert_text "0 de 2"

    user.create_strava_connection!(athlete_id: 1, access_token: "tok", refresh_token: "ref", synced_at: nil,
                                   expires_at: 1.hour.from_now, scopes: "read,activity:read_all")
    Strava::Client.test_double = FakeStravaClient.new(activities_list: [
      { "id" => 1, "sport_type" => "Walk", "name" => "Caminhada", "distance" => 3_000.0,
        "moving_time" => 45 * 60, "total_elevation_gain" => 40.0,
        "start_date_local" => "#{Date.current.iso8601}T07:10:00Z", "map" => { "summary_polyline" => "" } }
    ])

    visit root_url

    assert_text "Caminhada ligada ao Strava."
    assert_no_selector "[data-controller=strava-sync]"
    assert_text "1 de 2"
  end

  test "voltar para Caminhadas depois da busca automática mostra a caminhada nova" do
    user = users(:viajante)
    sign_in_as user
    visit walks_url

    user.create_strava_connection!(athlete_id: 1, access_token: "tok", refresh_token: "ref", synced_at: nil,
                                   expires_at: 1.hour.from_now, scopes: "read,activity:read_all")
    Strava::Client.test_double = FakeStravaClient.new(activities_list: [
      { "id" => 1, "sport_type" => "Walk", "name" => "Volta do lago", "distance" => 2_000.0,
        "moving_time" => 1_200, "total_elevation_gain" => 10.0,
        "start_date_local" => "#{Date.current.iso8601}T07:10:00Z", "map" => { "summary_polyline" => "" } }
    ])
    click_on "Semana"
    assert_text "1 caminhada nova do Strava."

    go_back until_path: walks_path

    assert_text "Volta do lago"
  end

  test "o aviso aparece uma vez só: ao voltar para a tela, ele já saiu" do
    user = users(:viajante)
    sign_in_as user
    user.create_strava_connection!(athlete_id: 1, access_token: "tok", refresh_token: "ref", synced_at: 1.minute.ago,
                                   expires_at: 1.hour.from_now, scopes: "read,activity:read_all")
    Strava::Client.test_double = FakeStravaClient.new

    visit root_url
    click_on "Buscar no Strava"
    assert_text "Nada novo no Strava."
    click_on "Credencial"
    assert_current_path credential_path

    go_back until_path: root_path

    assert_selector "[data-testid=dashboard]"
    assert_no_text "Nada novo no Strava."
  end

  private
    # A tela de antes pode voltar em mais de um passo.
    def go_back(until_path:)
      3.times do
        page.go_back
        break if page.has_current_path?(until_path, wait: 1)
      end
      assert_current_path until_path
    end
end
