class CreateStravaConnections < ActiveRecord::Migration[8.1]
  def change
    create_table :strava_connections do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.bigint :athlete_id, null: false
      t.string :access_token, null: false
      t.string :refresh_token, null: false
      t.datetime :expires_at, null: false
      t.string :scopes, null: false, default: ""
      t.boolean :write_back, null: false, default: true
      t.datetime :synced_at

      t.timestamps
    end
  end
end
