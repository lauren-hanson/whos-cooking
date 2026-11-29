class RemoveHeadcountHelpersRecipeFromMeals < ActiveRecord::Migration[8.1]
  def change
    remove_column :meals, :headcount, :integer
    remove_column :meals, :helpers, :string
    remove_column :meals, :recipe_url, :string
  end
end
