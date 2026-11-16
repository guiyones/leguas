require "test_helper"

class Strava::ConnectionTest < ActiveSupport::TestCase
  test "tokens ficam criptografados" do
    connection = users(:viajante).create_strava_connection!(athlete_id: 1, access_token: "abc", refresh_token: "def", expires_at: 1.hour.from_now)
    raw = Strava::Connection.connection.select_value("SELECT access_token FROM strava_connections WHERE id = #{connection.id}")

    assert_not_equal "abc", raw
    assert_equal "abc", connection.reload.access_token
  end

  test "escreve só com o escopo e o interruptor ligado" do
    assert Strava::Connection.new(scopes: "read,activity:read_all,activity:write", write_back: true).can_write?
    assert_not Strava::Connection.new(scopes: "read,activity:read_all", write_back: true).can_write?
    assert_not Strava::Connection.new(scopes: "activity:write", write_back: false).can_write?
  end

  test "busca vencida depois de 5 minutos" do
    assert Strava::Connection.new(synced_at: nil).sync_due?
    assert Strava::Connection.new(synced_at: 6.minutes.ago).sync_due?
    assert_not Strava::Connection.new(synced_at: 2.minutes.ago).sync_due?
  end
end
