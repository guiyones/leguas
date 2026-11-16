# Substitui Strava::Client nos testes: sem rede, e registra cada chamada.
class FakeStravaClient
  attr_accessor :activities_list, :details, :refresh_error, :fetch_error, :exchange_error
  attr_reader :calls

  def initialize(activities_list: [], details: {}, refresh_error: nil, fetch_error: nil, exchange_error: nil)
    @activities_list = activities_list
    @details = details
    @refresh_error = refresh_error
    @fetch_error = fetch_error
    @exchange_error = exchange_error
    @calls = []
  end

  def authorize_url(redirect_uri:, state:)
    record(:authorize_url, redirect_uri:, state:)
    "https://www.strava.com/oauth/authorize?state=#{state}"
  end

  def exchange_code(code)
    record(:exchange_code, code)
    raise exchange_error if exchange_error
    { "access_token" => "access", "refresh_token" => "refresh", "expires_at" => 6.hours.from_now.to_i, "athlete" => { "id" => 1 } }
  end

  def refresh(refresh_token)
    record(:refresh, refresh_token)
    raise refresh_error if refresh_error
    { "access_token" => "access-novo", "refresh_token" => "refresh-novo", "expires_at" => 6.hours.from_now.to_i }
  end

  def deauthorize(access_token)
    record(:deauthorize, access_token)
    nil
  end

  def activities(access_token, after:)
    record(:activities, access_token, after:)
    raise fetch_error if fetch_error
    activities_list
  end

  def activity(access_token, id)
    record(:activity, access_token, id)
    raise fetch_error if fetch_error
    details.fetch(id)
  end

  def update_description(access_token, id, description)
    record(:update_description, access_token, id, description)
    details[id] = (details[id] || {}).merge("description" => description)
  end

  private
    def record(name, *args, **kwargs)
      @calls << [ name, *args ] + (kwargs.empty? ? [] : [ kwargs ])
    end
end
