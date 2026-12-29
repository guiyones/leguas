class AddStravaLinkedToWalks < ActiveRecord::Migration[8.1]
  def change
    add_column :walks, :strava_linked, :boolean, null: false, default: false
  end
end
