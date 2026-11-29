class Staple < ApplicationRecord
  belongs_to :trip, touch: true
  validates :item, presence: true, length: { maximum: 80 }
  validates :who, length: { maximum: 60 }
end
