require "test_helper"

class Strava::ConnectionTest < ActiveSupport::TestCase
  test "tokens ficam criptografados" do
    connection = users(:viajante).create_strava_connection!(athlete_id: 1, access_token: "abc", refresh_token: "def", expires_at: 1.hour.from_now)
    raw = Strava::Connection.connection.select_value("SELECT access_token FROM strava_connections WHERE id = #{connection.id}")

    assert_not_equal "abc", raw
    assert_equal "abc", connection.reload.access_token
  end

  test "busca vencida depois de 5 minutos" do
    assert Strava::Connection.new(synced_at: nil).sync_due?
    assert Strava::Connection.new(synced_at: 6.minutes.ago).sync_due?
    assert_not Strava::Connection.new(synced_at: 2.minutes.ago).sync_due?
  end

  test "busca usa token renovado quando venceu" do
    connection = connect(expires_at: 1.minute.ago)
    fake = FakeStravaClient.new
    def fake.refresh(token) = super.merge("access_token" => "novo", "refresh_token" => "r2", "expires_at" => 2.hours.from_now.to_i)

    connection.sync!(client: fake)

    assert_equal "novo", connection.reload.access_token
    assert_equal "r2", connection.refresh_token
    assert_equal "novo", fake.calls.find { it.first == :activities }[1]
  end

  test "refresh recusado apaga a conexão e devolve nil" do
    connection = connect(expires_at: 1.minute.ago)
    users(:viajante).walks.create!(km: 2, walked_on: Date.current)
    fake = FakeStravaClient.new(refresh_error: Strava::Unauthorized.new)

    assert_nil connection.sync!(client: fake)
    assert_not Strava::Connection.exists?(connection.id)
    assert_equal 1, users(:viajante).walks.count
  end

  test "busca recusada apaga a conexão e vai para o log" do
    connection = connect
    log = capture_log do
      assert_nil connection.sync!(client: FakeStravaClient.new(fetch_error: Strava::Unauthorized.new("401")))
    end

    assert_not Strava::Connection.exists?(connection.id)
    assert_match "Strava: acesso recusado na busca (Strava::Unauthorized: 401)", log
  end

  test "recusa de um token que outra busca já renovou não apaga a conexão" do
    connection = connect(expires_at: 1.minute.ago)
    fake = FakeStravaClient.new
    fake.define_singleton_method(:refresh) do |_|
      Strava::Connection.find(connection.id).update!(access_token: "novo", refresh_token: "r2", expires_at: 2.hours.from_now)
      raise Strava::Unauthorized
    end

    assert_nil connection.sync!(client: fake)
    assert_equal "r2", Strava::Connection.find(connection.id).refresh_token
  end

  test "busca não vencida não chama o Strava, nem duas seguidas" do
    connection = connect
    fake = FakeStravaClient.new

    assert_kind_of Strava::Importer::Result, connection.sync!(client: fake)
    assert connection.sync!(client: fake).empty?
    assert_equal 1, fake.calls.count { it.first == :activities }

    recent = connect(synced_at: 1.minute.ago)
    assert recent.sync!(client: fake).empty?
    assert_equal 1, fake.calls.count { it.first == :activities }
  end

  test "force busca mesmo antes de 5 minutos, mas não duas vezes no mesmo instante" do
    connection = connect(synced_at: 2.minutes.ago)
    fake = FakeStravaClient.new

    assert connection.sync!(client: fake, force: true)
    assert connection.sync!(client: fake, force: true).empty?
    assert_equal 1, fake.calls.count { it.first == :activities }
  end

  test "erro do Strava na busca devolve nil, mantém a conexão e vai para o log" do
    connection = connect
    log = capture_log do
      assert_nil connection.sync!(client: FakeStravaClient.new(fetch_error: Strava::Error.new("fora do ar")))
    end

    assert Strava::Connection.exists?(connection.id)
    assert_match "Strava: busca falhou (Strava::Error: fora do ar)", log
  end

  test "busca pede só os últimos 7 dias" do
    fake = FakeStravaClient.new
    connect.sync!(client: fake)

    assert_equal (Date.current - 7).beginning_of_day, fake.calls.find { it.first == :activities }.last[:after]
  end

  test "connect! guarda atleta, tokens e escopos" do
    fake = FakeStravaClient.new
    connection = Strava::Connection.connect!(users(:viajante), code: "abc", scopes: "read,activity:write", client: fake)

    assert_equal [ [ :exchange_code, "abc" ] ], fake.calls
    assert_equal 1, connection.athlete_id
    assert_equal "access", connection.access_token
    assert_equal "refresh", connection.refresh_token
    assert_equal "read,activity:write", connection.scopes
    assert connection.expires_at > 5.hours.from_now

    again = Strava::Connection.connect!(users(:viajante), code: "xyz", scopes: "read", client: fake)
    assert_equal connection.id, again.id
    assert_equal "read", again.scopes
  end

  private
    def connect(expires_at: 1.hour.from_now, synced_at: nil)
      users(:viajante).strava_connection&.destroy
      users(:viajante).create_strava_connection!(athlete_id: 1, access_token: "tok", refresh_token: "ref", expires_at:, synced_at:, scopes: "read,activity:read_all,activity:write")
    end
end
