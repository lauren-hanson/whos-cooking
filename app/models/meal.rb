class Meal < ApplicationRecord
  belongs_to :trip, touch: true
  has_many :shopping_items, -> { order(:position) }, dependent: :destroy

  validates :kind, inclusion: { in: Trip::KINDS }
  validates :date, presence: true, uniqueness: { scope: [ :trip_id, :kind ], message: "already has a cook" }
  validates :cook, presence: true, length: { maximum: 60 }
  validates :dish, :cleanup, length: { maximum: 120 }
  validates :notes, length: { maximum: 1000 }
  validate :slot_belongs_to_trip

  def slot_key = "#{date.iso8601}-#{kind}"
  def label = kind.capitalize
  def title = "#{date.strftime("%A")} #{kind}"

  # Ingredients as one-per-line text, for the form.
  def ingredients_text
    shopping_items.map(&:name).join("\n")
  end

  # Replace ingredients from text, keeping the "done" tick on items that stay.
  def ingredients_text=(text)
    @ingredients_text = text
  end

  after_save :sync_ingredients, if: -> { !@ingredients_text.nil? }

  # Everything needed to undo "Give up this meal".
  def undo_snapshot
    { "trip_id" => trip_id, "date" => date.iso8601, "kind" => kind, "cook" => cook, "dish" => dish,
      "cleanup" => cleanup, "notes" => notes, "items" => shopping_items.map { [ it.name, it.done ] } }
  end

  def self.from_undo_snapshot(trip, snapshot)
    trip.meals.new(date: Date.iso8601(snapshot["date"]), kind: snapshot["kind"], cook: snapshot["cook"],
                   dish: snapshot["dish"], cleanup: snapshot["cleanup"], notes: snapshot["notes"])
  end

  def restore_shopping_items(items)
    Array(items).first(60).each_with_index do |(name, done), i|
      shopping_items.create!(name: name.to_s.first(80), done: done == true, position: i)
    end
  end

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
