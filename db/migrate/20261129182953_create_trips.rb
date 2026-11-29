class CreateTrips < ActiveRecord::Migration[8.0]
  def change
    create_table :trips do |t|
      t.string :name, null: false
      t.string :token
      t.date :start_date, null: false
      t.date :end_date, null: false
      t.string :first_meal, null: false, default: "breakfast"
      t.string :last_meal, null: false, default: "dinner"
      t.string :meal_kinds, null: false, default: "breakfast,lunch,dinner"
      t.text :notes

      t.timestamps
    end
    add_index :trips, :token, unique: true
  end
end
