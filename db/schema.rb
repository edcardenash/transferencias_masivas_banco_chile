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

ActiveRecord::Schema[7.1].define(version: 2026_12_22_134500) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "recipients", force: :cascade do |t|
    t.string "company_name"
    t.string "payee_name"
    t.string "payee_rut"
    t.string "bank_name"
    t.string "bank_rut"
    t.string "account_type"
    t.string "account_number"
    t.string "email"
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((payee_name)::text) text_pattern_ops", name: "index_recipients_on_lower_payee_name"
    t.index "regexp_replace(lower((payee_rut)::text), '[^0-9k]'::text, ''::text, 'g'::text) text_pattern_ops", name: "index_recipients_on_normalized_rut"
    t.index ["last_used_at"], name: "index_recipients_on_last_used_at"
    t.index ["payee_rut", "bank_name", "account_number"], name: "index_recipients_on_payee_bank_account"
  end

  create_table "transfers", force: :cascade do |t|
    t.bigint "recipient_id", null: false
    t.string "company_name", null: false
    t.string "document_type", null: false
    t.string "document_number", null: false
    t.decimal "amount", precision: 12, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_name"], name: "index_transfers_on_company_name"
    t.index ["recipient_id"], name: "index_transfers_on_recipient_id"
  end

  add_foreign_key "transfers", "recipients"
end
