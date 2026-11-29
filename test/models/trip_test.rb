require "test_helper"

class TripTest < ActiveSupport::TestCase
  def trip(**attrs)
    Trip.new({ name: "Lake weekend", start_date: Date.new(2026, 12, 3), end_date: Date.new(2026, 12, 6),
               first_meal: "dinner", last_meal: "breakfast", meal_kinds_list: Trip::KINDS }.merge(attrs))
  end

  test "Thursday dinner to Sunday breakfast makes eight meals" do
    t = trip
    assert t.valid?
    assert_equal %w[2026-12-03-dinner 2026-12-04-breakfast 2026-12-04-lunch 2026-12-04-dinner
                    2026-12-05-breakfast 2026-12-05-lunch 2026-12-05-dinner 2026-12-06-breakfast], t.slots.map(&:key)
    assert_equal 4, t.days.size
  end

  test "dinners only" do
    t = trip(meal_kinds_list: %w[dinner], first_meal: "dinner", last_meal: "dinner")
    assert_equal 4, t.slots.size
    assert t.slots.all? { it.kind == "dinner" }
  end

  test "single day trip" do
    t = trip(end_date: Date.new(2026, 12, 3), first_meal: "breakfast", last_meal: "lunch")
    assert_equal %w[breakfast lunch], t.slots.map(&:kind)
  end

  test "rejects departure before arrival, no meals, and too long" do
    refute trip(end_date: Date.new(2026, 12, 1)).valid?
    refute trip(meal_kinds_list: []).valid?
    refute trip(end_date: Date.new(2027, 1, 30)).valid?
    refute trip(end_date: Date.new(2026, 12, 3), first_meal: "dinner", last_meal: "breakfast").valid?
  end

  test "token is unguessable and used in the URL" do
    t = trip.tap(&:save!)
    assert_equal 24, t.token.length
    assert_equal t.token, t.to_param
  end

  test "ingredients keep their ticks when the list is edited" do
    t = trip.tap(&:save!)
    meal = t.meals.create!(date: t.start_date, kind: "dinner", cook: "Kim", ingredients_text: "tortillas, beans\ncheese")
    assert_equal %w[tortillas beans cheese], meal.shopping_items.map(&:name)
    meal.shopping_items.find_by(name: "beans").update!(done: true)
    meal.update!(ingredients_text: "beans\nsalsa")
    assert_equal({ "beans" => true, "salsa" => false }, meal.shopping_items.reload.to_h { [ it.name, it.done ] })
  end

  test "a meal must be one of the trip's slots" do
    t = trip.tap(&:save!)
    refute t.meals.new(date: t.start_date, kind: "breakfast", cook: "Kim").valid?
  end
end
