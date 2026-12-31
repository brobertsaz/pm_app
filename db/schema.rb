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

ActiveRecord::Schema[8.1].define(version: 2026_12_30_290000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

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

  create_table "assignments", force: :cascade do |t|
    t.bigint "card_id", null: false
    t.bigint "user_id", null: false
    t.index ["card_id", "user_id"], name: "index_assignments_on_card_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_assignments_on_user_id"
  end

  create_table "boards", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "color", default: "green", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "trello_download"
    t.string "invite_token"
    t.datetime "invite_expires_at"
    t.index ["invite_token"], name: "index_boards_on_invite_token", unique: true
    t.index ["user_id"], name: "index_boards_on_user_id"
  end

  create_table "card_blocks", force: :cascade do |t|
    t.bigint "card_id", null: false
    t.bigint "blocker_id", null: false
    t.index ["blocker_id"], name: "index_card_blocks_on_blocker_id"
    t.index ["card_id", "blocker_id"], name: "index_card_blocks_on_card_id_and_blocker_id", unique: true
  end

  create_table "card_labels", force: :cascade do |t|
    t.bigint "card_id", null: false
    t.bigint "label_id", null: false
    t.index ["card_id", "label_id"], name: "index_card_labels_on_card_id_and_label_id", unique: true
    t.index ["label_id"], name: "index_card_labels_on_label_id"
  end

  create_table "cards", force: :cascade do |t|
    t.bigint "list_id", null: false
    t.string "title", null: false
    t.text "description", default: "", null: false
    t.date "due_on"
    t.integer "position", null: false
    t.datetime "archived_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "trello_link"
    t.string "repeats"
    t.bigint "repeated_from_id"
    t.index ["due_on"], name: "index_cards_on_due_on"
    t.index ["list_id"], name: "index_cards_on_list_id"
    t.index ["repeated_from_id"], name: "index_cards_on_repeated_from_id"
  end

  create_table "checklist_items", force: :cascade do |t|
    t.bigint "card_id", null: false
    t.string "title", null: false
    t.boolean "done", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "due_on"
    t.index ["card_id"], name: "index_checklist_items_on_card_id"
    t.index ["due_on"], name: "index_checklist_items_on_due_on"
  end

  create_table "comments", force: :cascade do |t|
    t.bigint "card_id", null: false
    t.bigint "user_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "author_name"
    t.index ["card_id"], name: "index_comments_on_card_id"
    t.index ["user_id"], name: "index_comments_on_user_id"
  end

  create_table "labels", force: :cascade do |t|
    t.bigint "board_id", null: false
    t.string "name", null: false
    t.string "color", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["board_id"], name: "index_labels_on_board_id"
  end

  create_table "lists", force: :cascade do |t|
    t.bigint "board_id", null: false
    t.string "name", null: false
    t.integer "position", null: false
    t.boolean "done", default: false, null: false
    t.datetime "archived_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "collapsed", default: false, null: false
    t.string "color", null: false
    t.index ["board_id"], name: "index_lists_on_board_id"
    t.index ["board_id"], name: "index_lists_one_done_per_board", unique: true, where: "done"
  end

  create_table "memberships", force: :cascade do |t|
    t.bigint "board_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.index ["board_id", "user_id"], name: "index_memberships_on_board_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_memberships_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at", precision: nil
    t.datetime "remember_created_at", precision: nil
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at", precision: nil
    t.datetime "last_sign_in_at", precision: nil
    t.inet "current_sign_in_ip"
    t.inet "last_sign_in_ip"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "name"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "waitlist_entries", force: :cascade do |t|
    t.string "email", null: false
    t.datetime "created_at", null: false
    t.index ["email"], name: "index_waitlist_entries_on_email", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "assignments", "cards", on_delete: :cascade
  add_foreign_key "assignments", "users"
  add_foreign_key "boards", "users"
  add_foreign_key "card_blocks", "cards", column: "blocker_id", on_delete: :cascade
  add_foreign_key "card_blocks", "cards", on_delete: :cascade
  add_foreign_key "card_labels", "cards"
  add_foreign_key "card_labels", "labels"
  add_foreign_key "cards", "cards", column: "repeated_from_id", on_delete: :nullify
  add_foreign_key "cards", "lists"
  add_foreign_key "checklist_items", "cards"
  add_foreign_key "comments", "cards"
  add_foreign_key "comments", "users"
  add_foreign_key "labels", "boards"
  add_foreign_key "lists", "boards"
  add_foreign_key "memberships", "boards"
  add_foreign_key "memberships", "users"
end
