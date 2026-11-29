class Trip < ApplicationRecord
  KINDS = %w[breakfast lunch dinner].freeze
  MAX_DAYS = 21

  Slot = Data.define(:date, :kind) do
    def label = kind.capitalize
    def key = "#{date.iso8601}-#{kind}"
  end

  has_secure_token :token, length: 24
  has_many :meals, dependent: :destroy
  has_many :staples, -> { order(:created_at) }, dependent: :destroy

  broadcasts_refreshes

  validates :name, presence: true, length: { maximum: 80 }
  validates :start_date, :end_date, presence: true
  validates :first_meal, :last_meal, inclusion: { in: KINDS }
  validates :notes, length: { maximum: 4000 }
  validate :sensible_dates
  validate :has_meals

  def to_param = token

  def meal_kinds_list
    KINDS & meal_kinds.to_s.split(",")
  end

  def meal_kinds_list=(list)
    self.meal_kinds = (KINDS & Array(list).map(&:to_s)).join(",")
  end

  # Ordered days, each with the meal slots to plan that day.
  def days
    return [] unless start_date && end_date && end_date >= start_date

    (start_date..[ end_date, start_date + (MAX_DAYS - 1) ].min).filter_map do |date|
      kinds = meal_kinds_list.select do |kind|
        i = KINDS.index(kind)
        (date != start_date || i >= KINDS.index(first_meal).to_i) &&
          (date != end_date || i <= KINDS.index(last_meal).to_i)
      end
      [ date, kinds.map { |k| Slot.new(date:, kind: k) } ] if kinds.any?
    end
  end

  def slots = days.flat_map(&:last)

  def slot?(date, kind)
    slots.any? { |s| s.date == date && s.kind == kind }
  end

  # { "2026-12-03-dinner" => Meal }
  def meals_by_slot
    @meals_by_slot ||= meals.includes(:shopping_items).index_by(&:slot_key)
  end

  def covered_count
    slots.count { |s| meals_by_slot.key?(s.key) }
  end

  private
    def sensible_dates
      return unless start_date && end_date
      if end_date < start_date
        errors.add(:end_date, "is before the arrival date")
      elsif (end_date - start_date).to_i + 1 > MAX_DAYS
        errors.add(:base, "Trips can be up to #{MAX_DAYS} days")
      end
    end

    def has_meals
      if meal_kinds_list.empty?
        errors.add(:base, "Choose at least one meal to plan")
      elsif errors.none? && slots.empty?
        errors.add(:base, "Those settings leave no meals to plan. Check the first and last meal")
      end
    end
end
