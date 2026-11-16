class Strava::Connection < ApplicationRecord
  SYNC_INTERVAL = 5.minutes

  belongs_to :user

  encrypts :access_token, :refresh_token

  def can_write?
    write_back? && scopes.split(",").include?("activity:write")
  end

  def sync_due?
    synced_at.nil? || synced_at < SYNC_INTERVAL.ago
  end
end
