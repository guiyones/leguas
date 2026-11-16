# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_11_16_120003) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "auth_tokens", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "code", null: false
    t.datetime "expires_at", null: false
    t.datetime "used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "code"], name: "index_auth_tokens_on_user_id_and_code"
    t.index ["user_id"], name: "index_auth_tokens_on_user_id"
  end

  create_table "celebrations", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "key", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "key"], name: "index_celebrations_on_user_id_and_key", unique: true
    t.index ["user_id"], name: "index_celebrations_on_user_id"
  end

  create_table "missions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.date "date", null: false
    t.decimal "goal_km", precision: 4, scale: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "date"], name: "index_missions_on_user_id_and_date", unique: true
    t.index ["user_id"], name: "index_missions_on_user_id"
  end

  create_table "routes", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name", null: false
    t.decimal "km", precision: 5, scale: 2, null: false
    t.integer "duration_s"
    t.string "note"
    t.json "trace"
    t.string "trace_source"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_routes_on_user_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "token"
    t.datetime "expires_at"
    t.datetime "last_active_at"
    t.string "user_agent"
    t.string "ip_address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token"], name: "index_sessions_on_token", unique: true
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "stair_sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.date "climbed_on", null: false
    t.integer "climbs", null: false
    t.decimal "load_kg", precision: 4, scale: 1
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "climbed_on"], name: "index_stair_sessions_on_user_id_and_climbed_on"
    t.index ["user_id"], name: "index_stair_sessions_on_user_id"
  end

  create_table "strava_connections", force: :cascade do |t|
    t.integer "user_id", null: false
    t.bigint "athlete_id", null: false
    t.string "access_token", null: false
    t.string "refresh_token", null: false
    t.datetime "expires_at", null: false
    t.string "scopes", default: "", null: false
    t.boolean "write_back", default: true, null: false
    t.datetime "synced_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_strava_connections_on_user_id", unique: true
  end

  create_table "strava_ignored_activities", force: :cascade do |t|
    t.integer "user_id", null: false
    t.bigint "activity_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "activity_id"], name: "index_strava_ignored_activities_on_user_id_and_activity_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "name"
    t.decimal "daily_goal_km", precision: 4, scale: 1, default: "3.0"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "stair_steps"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "walks", force: :cascade do |t|
    t.integer "user_id", null: false
    t.date "walked_on", null: false
    t.decimal "km", precision: 5, scale: 2, null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "load_kg", precision: 4, scale: 1
    t.integer "duration_s"
    t.integer "steps"
    t.integer "elevation_gain_m"
    t.integer "route_id"
    t.bigint "strava_activity_id"
    t.json "trace"
    t.boolean "strava_linked", default: false, null: false
    t.index ["route_id"], name: "index_walks_on_route_id"
    t.index ["user_id", "strava_activity_id"], name: "index_walks_on_user_id_and_strava_activity_id", unique: true, where: "strava_activity_id IS NOT NULL"
    t.index ["user_id", "walked_on"], name: "index_walks_on_user_id_and_walked_on"
    t.index ["user_id"], name: "index_walks_on_user_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "auth_tokens", "users"
  add_foreign_key "celebrations", "users"
  add_foreign_key "missions", "users"
  add_foreign_key "routes", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "stair_sessions", "users"
  add_foreign_key "strava_connections", "users"
  add_foreign_key "strava_ignored_activities", "users"
  add_foreign_key "walks", "routes", on_delete: :nullify
  add_foreign_key "walks", "users"
end
