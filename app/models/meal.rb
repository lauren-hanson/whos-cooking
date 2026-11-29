class Meal < ApplicationRecord
  belongs_to :trip, touch: true
  has_many :shopping_items, -> { order(:position) }, dependent: :destroy

  validates :kind, inclusion: { in: Trip::KINDS }
  validates :date, presence: true, uniqueness: { scope: [ :trip_id, :kind ], message: "already has a cook" }
  validates :cook, presence: true, length: { maximum: 60 }
  validates :dish, :helpers, :cleanup, length: { maximum: 120 }
  validates :notes, length: { maximum: 1000 }
  validates :headcount, numericality: { only_integer: true, in: 1..200 }, allow_nil: true
  validates :recipe_url, format: { with: %r{\Ahttps?://\S+\z}, message: "must start with https://" }, allow_blank: true
  validate :slot_belongs_to_trip

  def slot_key = "#{date.iso8601}-#{kind}"
  def label = kind.capitalize

  # Ingredients as one-per-line text, for the form.
  def ingredients_text
    shopping_items.map(&:name).join("\n")
  end

  # Replace ingredients from text, keeping the "done" tick on items that stay.
  def ingredients_text=(text)
    @ingredients_text = text
  end

  after_save :sync_ingredients, if: -> { !@ingredients_text.nil? }

  private
    def sync_ingredients
      names = @ingredients_text.to_s.split(/\n|,/).map(&:strip).reject(&:blank?).uniq(&:downcase).first(60)
      done = shopping_items.reload.to_h { |i| [ i.name.downcase, i.done ] }
      transaction do
        shopping_items.delete_all
        names.each_with_index do |name, i|
          shopping_items.create!(name: name.first(80), done: done[name.downcase] || false, position: i)
        end
      end
      @ingredients_text = nil
    end

    def slot_belongs_to_trip
      errors.add(:base, "That meal isn't part of this trip") if trip && date && kind && !trip.slot?(date, kind)
    end
end
