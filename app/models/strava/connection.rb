class Strava::Connection < ApplicationRecord
  SYNC_INTERVAL = 5.minutes
  FORCE_INTERVAL = 10.seconds
  TOKEN_MARGIN = 1.minute

  belongs_to :user

  encrypts :access_token, :refresh_token

  def self.connect!(user, code:, scopes:, client:)
    tokens = client.exchange_code(code)
    connection = user.strava_connection || user.build_strava_connection
    connection.update!(
      athlete_id: tokens.dig("athlete", "id"),
      access_token: tokens["access_token"],
      refresh_token: tokens["refresh_token"],
      expires_at: Time.at(tokens["expires_at"]),
      scopes: scopes
    )
    connection
  end

  def can_write?
    write_back? && scopes.split(",").include?("activity:write")
  end

  def sync_due?
    synced_at.nil? || synced_at < SYNC_INTERVAL.ago
  end

  # Devolve nil só quando a busca falhou. Busca pulada (não vencida, ou outra
  # acabou de rodar) devolve resultado vazio, como uma busca sem nada novo.
  def sync!(client: Strava::Client.new, force: false)
    return Strava::Importer::Result.none unless claim_sync(force)

    token = fresh_access_token(client)
    after = (Date.current - Backdatable::RETROACTIVE_DAYS).beginning_of_day
    Strava::Importer.new(user, client:).import(client.activities(token, after:))
  rescue Strava::Unauthorized
    destroy
    nil
  rescue Strava::Error => error
    Rails.logger.warn("Strava: busca falhou (#{error.class}: #{error.message})")
    nil
  end

  def fresh_access_token(client)
    if expires_at < TOKEN_MARGIN.from_now
      tokens = client.refresh(refresh_token)
      update!(access_token: tokens["access_token"], refresh_token: tokens["refresh_token"], expires_at: Time.at(tokens["expires_at"]))
    end

    access_token
  end

  private
    # Marca a busca de forma atômica: de duas chamadas juntas, só uma passa.
    def claim_sync(force)
      interval = force ? FORCE_INTERVAL : SYNC_INTERVAL
      self.class.where(id: id).where("synced_at IS NULL OR synced_at < ?", interval.ago).update_all(synced_at: Time.current) > 0
    end
end
