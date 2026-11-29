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

ActiveRecord::Schema[8.0].define(version: 2026_11_29_182956) do
  create_table "meals", force: :cascade do |t|
    t.integer "trip_id", null: false
    t.date "date", null: false
    t.string "kind", null: false
    t.string "cook", null: false
    t.string "dish"
    t.integer "headcount"
    t.string "helpers"
    t.string "cleanup"
    t.string "recipe_url"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["trip_id", "date", "kind"], name: "index_meals_on_trip_id_and_date_and_kind", unique: true
    t.index ["trip_id"], name: "index_meals_on_trip_id"
  end

  create_table "shopping_items", force: :cascade do |t|
    t.integer "meal_id", null: false
    t.string "name", null: false
    t.boolean "done", default: false, null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["meal_id"], name: "index_shopping_items_on_meal_id"
  end

  create_table "staples", force: :cascade do |t|
    t.integer "trip_id", null: false
    t.string "item", null: false
    t.string "who"
    t.boolean "done", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["trip_id"], name: "index_staples_on_trip_id"
  end

  create_table "trips", force: :cascade do |t|
    t.string "name", null: false
    t.string "token"
    t.date "start_date", null: false
    t.date "end_date", null: false
    t.string "first_meal", default: "breakfast", null: false
    t.string "last_meal", default: "dinner", null: false
    t.string "meal_kinds", default: "breakfast,lunch,dinner", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token"], name: "index_trips_on_token", unique: true
  end

  add_foreign_key "meals", "trips"
  add_foreign_key "shopping_items", "meals"
  add_foreign_key "staples", "trips"
end
