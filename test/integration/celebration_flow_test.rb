require "test_helper"

# Tudo o que ficou pendente é mostrado numa festa só depois de registrar, editar ou buscar, e
# depois dela a pessoa chega à Semana aberta, e não a outro redirecionamento.
class CelebrationFlowTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-10"   # 2 km andados valem 1 km no mapa: Marco A1 nos 8 km
    sign_in :viajante
    @user = users(:viajante)
  end

  teardown { Strava::Client.test_double = nil }

  test "registrar uma caminhada com várias conquistas mostra todas e termina na Semana" do
    post walks_url, params: { walk: { km: "60", walked_on: Date.current.iso8601 } }

    assert_equal %w[ landmark:a1_mark landmark:a2_mark ], see_celebration
  end

  test "registrar uma escada que cumpre o ensaio mostra a insígnia e termina na Semana" do
    travel_to Date.new(2030, 2, 5).noon

    post stair_sessions_url, params: { stair_session: { climbs: "12", climbed_on: Date.current.iso8601 } }

    assert_equal %w[ phase:b1 ], see_celebration
  end

  test "editar uma caminhada que passa do marco mostra o carimbo e termina na Semana" do
    walk = walk_on(@user, 0, 2)

    patch walk_url(walk), params: { walk: { km: "9" } }

    assert_equal %w[ landmark:a1_mark ], see_celebration
  end

  test "buscar no Strava com conquista mostra o carimbo e termina na Semana" do
    connect_strava_with_walk km: 9

    post strava_sync_url, params: { force: 1 }

    assert_equal %w[ landmark:a1_mark ], see_celebration
  end

  test "a busca automática com conquista também" do
    connect_strava_with_walk km: 9

    post strava_sync_url, as: :json, headers: { "HTTP_REFERER" => root_url }
    get response.parsed_body["visit"]

    assert_equal %w[ landmark:a1_mark ], see_celebration
  end

  test "a conquista que ficou por ver volta ao abrir a Semana, e o aviso espera por ela" do
    post walks_url, params: { walk: { km: "9", walked_on: Date.current.iso8601 } }

    get root_url
    assert_redirected_to celebration_url
    follow_redirect!
    assert_select ".flash", 0

    assert_equal %w[ landmark:a1_mark ], see_celebration
    assert_select ".flash--notice", text: "Caminhada registrada."
  end

  test "sem conquista pendente, registrar abre a Semana direto" do
    post walks_url, params: { walk: { km: "2", walked_on: Date.current.iso8601 } }

    assert_empty see_celebration
  end

  private
    # Aperta Continuar uma vez e devolve as chaves vistas.
    def see_celebration
      follow_redirects
      seen = css_select("input[name='keys[]']").map { it["value"] }

      if seen.any?
        post celebration_url, params: { keys: seen }
        follow_redirects
      end

      assert_equal root_path, path
      assert_select "[data-testid=dashboard]"
      seen
    end

    def follow_redirects
      hops = 0

      while response.redirect?
        hops += 1
        assert_operator hops, :<=, 3, "redirecionamento sem fim, em #{response.location}"
        follow_redirect!
      end

      assert_response :success
    end

    def connect_strava_with_walk(km:)
      @user.create_strava_connection!(athlete_id: 1, access_token: "tok", refresh_token: "ref", expires_at: 1.hour.from_now,
        scopes: "read,activity:read_all,activity:write")
      Strava::Client.test_double = FakeStravaClient.new(activities_list: [
        { "id" => 1, "sport_type" => "Walk", "name" => "Caminhada", "distance" => km * 1000.0, "moving_time" => 6000, "total_elevation_gain" => 10.0,
          "start_date_local" => "#{Date.current.iso8601}T07:10:00Z", "map" => { "summary_polyline" => "" } }
      ])
    end
end
