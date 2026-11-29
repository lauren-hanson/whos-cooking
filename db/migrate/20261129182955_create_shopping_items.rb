class CreateShoppingItems < ActiveRecord::Migration[8.0]
  def change
    create_table :shopping_items do |t|
      t.references :meal, null: false, foreign_key: true
      t.string :name, null: false
      t.boolean :done, null: false, default: false
      t.integer :position, null: false, default: 0

      t.timestamps
    end
  end
end
