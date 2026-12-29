class Strava::ConnectionsController < ApplicationController
  def new
    session[:strava_state] = SecureRandom.hex(16)
    redirect_to strava_client.authorize_url(redirect_uri: strava_authorization_url, state: session[:strava_state]), allow_other_host: true
  end

  def update
    Current.user.strava_connection&.update(params.expect(strava_connection: [ :write_back ]))
    redirect_to walks_path
  end

  def destroy
    if (connection = Current.user.strava_connection)
      begin
        strava_client.deauthorize(connection.fresh_access_token(strava_client))
      rescue Strava::Error => error
        # O Strava recusou ou está fora do ar: a conexão local sai do mesmo jeito.
        Rails.logger.warn("Strava: desconexão falhou (#{error.class}: #{error.message})")
      end
      connection.destroy
    end

    redirect_to walks_path, notice: "Strava desconectado."
  end

  private
    def strava_client = Strava::Client.test_double || Strava::Client.new
end
