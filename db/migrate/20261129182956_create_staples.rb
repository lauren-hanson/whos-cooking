class CreateStaples < ActiveRecord::Migration[8.0]
  def change
    create_table :staples do |t|
      t.references :trip, null: false, foreign_key: true
      t.string :item, null: false
      t.string :who
      t.boolean :done, null: false, default: false

      t.timestamps
    end
  end
end
