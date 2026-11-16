require "net/http"

# Fala com a API do Strava. O transporte é injetável: nos testes nada sai pela rede.
class Strava::Client
  OAUTH_URL = "https://www.strava.com/oauth"
  API_URL = "https://www.strava.com/api/v3"
  SCOPE = "activity:read_all,activity:write"

  # Só os testes de controller usam: um FakeStravaClient no lugar do cliente real.
  class_attribute :test_double

  # Transporte real: #call(method, url, params:, token:) -> [status, body].
  class NetTransport
    def call(method, url, params:, token:)
      uri = URI(url)
      uri.query = URI.encode_www_form(params) if method == :get && params.present?
      request = build_request(method, uri, params)
      request["Authorization"] = "Bearer #{token}" if token

      response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 10) { it.request(request) }
      [ response.code.to_i, response.body.to_s ]
    rescue SystemCallError, SocketError, IOError, Timeout::Error, OpenSSL::SSL::SSLError, Net::ProtocolError, Net::HTTPBadResponse => error
      raise Strava::Error, "falha de rede: #{error.class}"
    end

    private
      def build_request(method, uri, params)
        case method
        when :get then Net::HTTP::Get.new(uri)
        when :post then Net::HTTP::Post.new(uri).tap { it.set_form_data(params) }
        when :put then Net::HTTP::Put.new(uri).tap { it.set_form_data(params) }
        end
      end
  end

  def initialize(transport: NetTransport.new,
                 client_id: Rails.application.credentials.dig(:strava, :client_id),
                 client_secret: Rails.application.credentials.dig(:strava, :client_secret))
    @transport = transport
    @client_id = client_id
    @client_secret = client_secret
  end

  def authorize_url(redirect_uri:, state:)
    query = { client_id: @client_id, redirect_uri:, response_type: "code", approval_prompt: "auto", scope: SCOPE, state: }
    "#{OAUTH_URL}/authorize?#{query.to_query}"
  end

  def exchange_code(code)
    request(:post, "#{OAUTH_URL}/token", params: credentials.merge(code:, grant_type: "authorization_code"))
  end

  def refresh(refresh_token)
    request(:post, "#{OAUTH_URL}/token", params: credentials.merge(refresh_token:, grant_type: "refresh_token"), bad_request_unauthorized: true)
  end

  def deauthorize(access_token)
    request(:post, "#{OAUTH_URL}/deauthorize", params: { access_token: })
    nil
  end

  def activities(access_token, after:)
    request(:get, "#{API_URL}/athlete/activities", params: { after: after.to_i, per_page: 30 }, token: access_token)
  end

  def activity(access_token, id)
    request(:get, "#{API_URL}/activities/#{id}", token: access_token)
  end

  def update_description(access_token, id, description)
    request(:put, "#{API_URL}/activities/#{id}", params: { description: }, token: access_token)
  end

  private
    def credentials = { client_id: @client_id, client_secret: @client_secret }

    # No refresh, o Strava responde 400 (não 401) a um refresh token revogado.
    # O status real ainda precisa ser confirmado na Task 8, com credenciais de verdade.
    def request(method, url, params: {}, token: nil, bad_request_unauthorized: false)
      status, body = @transport.call(method, url, params:, token:)
      raise Strava::Unauthorized, "Strava recusou o acesso (#{status})" if status == 401 || (bad_request_unauthorized && status == 400)
      raise Strava::Error, "Strava respondeu #{status}" unless status.between?(200, 299)

      body.blank? ? {} : JSON.parse(body)
    rescue JSON::ParserError
      raise Strava::Error, "resposta do Strava ilegível"
    end
end
