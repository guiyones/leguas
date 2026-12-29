module Strava
  class Error < StandardError; end
  class Unauthorized < Error; end

  def self.table_name_prefix = "strava_"
end
