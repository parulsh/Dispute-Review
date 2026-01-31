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

ActiveRecord::Schema[8.1].define(version: 2026_01_29_142111) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "adjustments", force: :cascade do |t|
    t.integer "amount_cents", default: 0, null: false
    t.datetime "created_at", null: false
    t.string "currency", default: "USD", null: false
    t.bigint "dispute_id", null: false
    t.string "reason"
    t.index ["dispute_id"], name: "index_adjustments_on_dispute_id"
  end

  create_table "case_actions", force: :cascade do |t|
    t.string "action", null: false
    t.bigint "actor_id"
    t.datetime "created_at", null: false
    t.jsonb "details", default: {}, null: false
    t.bigint "dispute_id", null: false
    t.text "note"
    t.index ["actor_id"], name: "index_case_actions_on_actor_id"
    t.index ["created_at"], name: "index_case_actions_on_created_at"
    t.index ["dispute_id"], name: "index_case_actions_on_dispute_id"
  end

  create_table "charges", force: :cascade do |t|
    t.integer "amount_cents", default: 0, null: false
    t.datetime "created_at", null: false
    t.string "currency", default: "USD", null: false
    t.string "external_id", null: false
    t.datetime "updated_at", null: false
    t.index ["external_id"], name: "index_charges_on_external_id", unique: true
  end

  create_table "disputes", force: :cascade do |t|
    t.integer "amount_cents", default: 0, null: false
    t.bigint "charge_id", null: false
    t.datetime "closed_at"
    t.datetime "created_at", null: false
    t.string "currency", default: "USD", null: false
    t.string "external_id", null: false
    t.jsonb "external_payload", default: {}, null: false
    t.datetime "opened_at"
    t.string "status", default: "open", null: false
    t.datetime "status_occurred_at"
    t.datetime "updated_at", null: false
    t.index ["charge_id"], name: "index_disputes_on_charge_id"
    t.index ["closed_at"], name: "index_disputes_on_closed_at"
    t.index ["external_id"], name: "index_disputes_on_external_id", unique: true
    t.index ["opened_at"], name: "index_disputes_on_opened_at"
    t.index ["status"], name: "index_disputes_on_status"
  end

  create_table "evidence", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "dispute_id", null: false
    t.string "kind", null: false
    t.jsonb "metadata", default: {}, null: false
    t.index ["dispute_id"], name: "index_evidence_on_dispute_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.string "role", default: "read_only", null: false
    t.string "time_zone", default: "Etc/UTC", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  create_table "webhook_events", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "dispute_external_id", null: false
    t.string "event_key", null: false
    t.string "event_type", null: false
    t.datetime "occurred_at", null: false
    t.datetime "processed_at"
    t.jsonb "raw_payload", default: {}, null: false
    t.datetime "updated_at", null: false
    t.index ["dispute_external_id"], name: "index_webhook_events_on_dispute_external_id"
    t.index ["event_key"], name: "index_webhook_events_on_event_key", unique: true
    t.index ["event_type"], name: "index_webhook_events_on_event_type"
  end

  add_foreign_key "adjustments", "disputes"
  add_foreign_key "case_actions", "disputes"
  add_foreign_key "disputes", "charges"
  add_foreign_key "evidence", "disputes"
end
