class CreateMeals < ActiveRecord::Migration[8.0]
  def change
    create_table :meals do |t|
      t.references :trip, null: false, foreign_key: true
      t.date :date, null: false
      t.string :kind, null: false
      t.string :cook, null: false
      t.string :dish
      t.integer :headcount
      t.string :helpers
      t.string :cleanup
      t.string :recipe_url
      t.text :notes

      t.timestamps
    end
    add_index :meals, [ :trip_id, :date, :kind ], unique: true
  end
end
