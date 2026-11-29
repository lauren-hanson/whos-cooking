class ShoppingItem < ApplicationRecord
  belongs_to :meal, touch: true
  validates :name, presence: true, length: { maximum: 80 }
end
