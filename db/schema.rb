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

ActiveRecord::Schema[8.1].define(version: 2026_12_25_000000) do
  create_table "accounts", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string "unconfirmed_email"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["confirmation_token"], name: "index_accounts_on_confirmation_token", unique: true
    t.index ["email"], name: "index_accounts_on_email", unique: true
    t.index ["reset_password_token"], name: "index_accounts_on_reset_password_token", unique: true
  end

  create_table "action_text_rich_texts", force: :cascade do |t|
    t.string "name", null: false
    t.text "body"
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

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

  create_table "comment_anchors", force: :cascade do |t|
    t.integer "comment_thread_id", null: false
    t.integer "entry_version_id", null: false
    t.text "quote", null: false
    t.string "prefix", default: "", null: false
    t.string "suffix", default: "", null: false
    t.integer "start_offset", null: false
    t.datetime "created_at", null: false
    t.index ["comment_thread_id", "entry_version_id"], name: "idx_on_comment_thread_id_entry_version_id_902538aeda", unique: true
    t.index ["entry_version_id"], name: "index_comment_anchors_on_entry_version_id"
  end

  create_table "comment_threads", force: :cascade do |t|
    t.integer "writing_entry_id", null: false
    t.string "status", default: "open", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["writing_entry_id"], name: "index_comment_threads_on_writing_entry_id"
  end

  create_table "comments", force: :cascade do |t|
    t.integer "comment_thread_id", null: false
    t.integer "account_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_comments_on_account_id"
    t.index ["comment_thread_id"], name: "index_comments_on_comment_thread_id"
  end

  create_table "crawled_urls", force: :cascade do |t|
    t.string "url", null: false
    t.string "status", default: "pending", null: false
    t.datetime "last_crawled_at"
    t.integer "crawl_attempts", default: 0, null: false
    t.integer "http_status"
    t.text "error_message"
    t.text "metadata_json"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["status"], name: "index_crawled_urls_on_status"
    t.index ["url"], name: "index_crawled_urls_on_url", unique: true
  end

  create_table "entry_versions", force: :cascade do |t|
    t.integer "writing_entry_id", null: false
    t.integer "number", null: false
    t.string "title", null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.index ["writing_entry_id", "number"], name: "index_entry_versions_on_writing_entry_id_and_number", unique: true
  end

  create_table "news_snapshots", force: :cascade do |t|
    t.string "source", null: false
    t.string "feed_url", null: false
    t.date "fetched_on", null: false
    t.integer "items_count", default: 0, null: false
    t.text "text", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["source", "fetched_on"], name: "index_news_snapshots_on_source_and_fetched_on", unique: true
  end

  create_table "posts", force: :cascade do |t|
    t.bigint "wp_id", null: false
    t.string "slug", null: false
    t.string "url", null: false
    t.string "title", null: false
    t.string "post_type", null: false
    t.string "classification_pattern"
    t.datetime "published_at", null: false
    t.datetime "modified_at"
    t.text "content_html"
    t.text "content_text"
    t.text "excerpt_html"
    t.string "author_name"
    t.text "categories_json"
    t.text "tags_json"
    t.text "links_json"
    t.integer "word_count", default: 0
    t.integer "link_count", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "read_at"
    t.index ["post_type"], name: "index_posts_on_post_type"
    t.index ["published_at"], name: "index_posts_on_published_at"
    t.index ["read_at"], name: "index_posts_on_read_at"
    t.index ["slug"], name: "index_posts_on_slug", unique: true
    t.index ["wp_id"], name: "index_posts_on_wp_id", unique: true
  end

  create_table "profiles", force: :cascade do |t|
    t.integer "account_id", null: false
    t.string "name"
    t.text "bio"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_profiles_on_account_id", unique: true
  end

  create_table "writing_entries", force: :cascade do |t|
    t.string "title", null: false
    t.text "content"
    t.integer "status", default: 0, null: false
    t.integer "visibility", default: 0, null: false
    t.integer "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "typing_duration_seconds", default: 0, null: false
    t.string "kind", default: "writing_practice", null: false
    t.index ["account_id", "created_at"], name: "index_writing_entries_on_account_id_and_created_at"
    t.index ["account_id", "kind", "created_at"], name: "index_writing_entries_on_account_id_and_kind_and_created_at"
    t.index ["account_id"], name: "index_writing_entries_on_account_id"
  end

  create_table "writing_prompts", force: :cascade do |t|
    t.string "prompt", null: false
    t.date "prompt_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["prompt_on"], name: "index_writing_prompts_on_prompt_on"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "comment_anchors", "comment_threads"
  add_foreign_key "comment_anchors", "entry_versions"
  add_foreign_key "comment_threads", "writing_entries"
  add_foreign_key "comments", "accounts"
  add_foreign_key "comments", "comment_threads"
  add_foreign_key "entry_versions", "writing_entries"
  add_foreign_key "profiles", "accounts"
  add_foreign_key "writing_entries", "accounts"
end
