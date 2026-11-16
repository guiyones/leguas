class CreateStravaIgnoredActivities < ActiveRecord::Migration[8.1]
  def change
    create_table :strava_ignored_activities do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.bigint :activity_id, null: false

      t.timestamps
    end
    add_index :strava_ignored_activities, [ :user_id, :activity_id ], unique: true
  end
end
