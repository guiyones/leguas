require "test_helper"

class Strava::ConnectionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in :viajante
    @user = users(:viajante)
    @fake = FakeStravaClient.new
    Strava::Client.test_double = @fake
    @connection = @user.create_strava_connection!(athlete_id: 1, access_token: "tok", refresh_token: "ref",
                                                  expires_at: 1.hour.from_now, scopes: "read,activity:read_all,activity:write")
  end

  teardown { Strava::Client.test_double = nil }

  test "desconectar chama o Strava, apaga a conexão e mantém as caminhadas" do
    @user.walks.create!(km: 2, walked_on: Date.current)

    assert_difference -> { Strava::Connection.count }, -1 do
      assert_no_difference -> { @user.walks.count } do
        delete strava_connection_url
      end
    end

    assert_equal [ [ :deauthorize, "tok" ] ], @fake.calls
    assert_redirected_to walks_path
    assert_equal "Strava desconectado.", flash[:notice]
  end

  test "desconectar renova o token vencido antes de revogar" do
    @connection.update!(expires_at: 1.minute.ago)

    delete strava_connection_url

    assert_equal [ :refresh, :deauthorize ], @fake.calls.map(&:first)
    assert_equal "access-novo", @fake.calls.last.last
  end

  test "desconectar apaga mesmo se o Strava falhar, e a falha fica no log" do
    def @fake.deauthorize(_) = raise(Strava::Error, "fora do ar")

    log = capture_log { delete strava_connection_url }

    assert_not Strava::Connection.exists?(@connection.id)
    assert_match "Strava: desconexão falhou (Strava::Error: fora do ar)", log
  end

  test "interruptor desliga a escrita" do
    patch strava_connection_url, params: { strava_connection: { write_back: "0" } }

    assert_redirected_to walks_path
    assert_not @connection.reload.write_back?
  end

  private
    def capture_log
      output = StringIO.new
      logger = Logger.new(output)
      Rails.logger.broadcast_to logger
      yield
      output.string
    ensure
      Rails.logger.stop_broadcasting_to logger
    end
end
