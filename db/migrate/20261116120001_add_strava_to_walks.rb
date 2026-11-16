class AddStravaToWalks < ActiveRecord::Migration[8.1]
  def change
    add_column :walks, :strava_activity_id, :bigint
    add_column :walks, :trace, :json
    add_index :walks, [ :user_id, :strava_activity_id ], unique: true, where: "strava_activity_id IS NOT NULL"
  end
end
