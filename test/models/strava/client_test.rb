require "test_helper"

class Strava::ClientTest < ActiveSupport::TestCase
  class RecordingTransport
    attr_reader :requests
    def initialize(*responses) = (@responses, @requests = responses, [])
    def call(method, url, params:, token:)
      @requests << { method:, url:, params:, token: }
      @responses.shift
    end
  end

  def client_with(*responses)
    transport = RecordingTransport.new(*responses)
    [ Strava::Client.new(transport:, client_id: "1", client_secret: "s"), transport ]
  end

  test "troca o código pelos tokens" do
    client, transport = client_with([ 200, { access_token: "a", refresh_token: "r", expires_at: 1, athlete: { id: 7 } }.to_json ])
    result = client.exchange_code("xyz")
    assert_equal 7, result.dig("athlete", "id")
    assert_equal({ client_id: "1", client_secret: "s", code: "xyz", grant_type: "authorization_code" }, transport.requests.last[:params])
    assert_equal "https://www.strava.com/oauth/token", transport.requests.last[:url]
    assert_equal :post, transport.requests.last[:method]
  end

  test "renova o token" do
    client, transport = client_with([ 200, { access_token: "b" }.to_json ])
    assert_equal "b", client.refresh("old")["access_token"]
    assert_equal({ client_id: "1", client_secret: "s", refresh_token: "old", grant_type: "refresh_token" }, transport.requests.last[:params])
  end

  test "refresh recusado com 400 vira não autorizado" do
    client, = client_with([ 400, { resource: "RefreshToken", field: "refresh_token", code: "invalid" }.to_json ])

    assert_raises(Strava::Unauthorized) { client.refresh("revogado") }
  end

  test "400 fora do refresh continua erro comum" do
    client, = client_with([ 400, "{}" ])

    error = assert_raises(Strava::Error) { client.exchange_code("x") }
    assert_not_kind_of Strava::Unauthorized, error
  end

  test "lista as atividades depois de um momento, com o token" do
    client, transport = client_with([ 200, "[]" ])
    assert_equal [], client.activities("tok", after: Time.at(1_700_000_000))
    assert_equal({ after: 1_700_000_000, per_page: 30 }, transport.requests.last[:params])
    assert_equal "tok", transport.requests.last[:token]
    assert_equal "https://www.strava.com/api/v3/athlete/activities", transport.requests.last[:url]
    assert_equal :get, transport.requests.last[:method]
  end

  test "busca uma atividade" do
    client, transport = client_with([ 200, { id: 5 }.to_json ])
    assert_equal 5, client.activity("tok", 5)["id"]
    assert_equal "https://www.strava.com/api/v3/activities/5", transport.requests.last[:url]
  end

  test "atualiza a descrição com PUT" do
    client, transport = client_with([ 200, { id: 5, description: "oi" }.to_json ])
    client.update_description("tok", 5, "oi")
    assert_equal :put, transport.requests.last[:method]
    assert_equal({ description: "oi" }, transport.requests.last[:params])
  end

  test "desautoriza com o token" do
    client, transport = client_with([ 200, "{}" ])
    client.deauthorize("tok")
    assert_equal "https://www.strava.com/oauth/deauthorize", transport.requests.last[:url]
    assert_equal({ access_token: "tok" }, transport.requests.last[:params])
  end

  test "401 vira Unauthorized e 500 vira Error" do
    client = ->(status) { client_with([ status, "{}" ]).first }
    assert_raises(Strava::Unauthorized) { client.(401).activity("t", 1) }
    assert_raises(Strava::Error) { client.(500).activity("t", 1) }
  end

  test "url de autorização pede os dois escopos" do
    url = Strava::Client.new(client_id: "1", client_secret: "s").authorize_url(redirect_uri: "http://localhost:3000/strava/authorization", state: "abc")
    assert_includes url, "scope=activity%3Aread_all%2Cactivity%3Awrite"
    assert_includes url, "state=abc"
    assert_includes url, "response_type=code"
  end
end
