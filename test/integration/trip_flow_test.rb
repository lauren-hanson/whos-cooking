require "test_helper"

class TripFlowTest < ActionDispatch::IntegrationTest
  def create_trip
    post trips_path, params: { trip: { name: "Lake weekend", start_date: "2026-12-03", end_date: "2026-12-06",
                                       first_meal: "dinner", last_meal: "breakfast", meal_kinds_list: [ "", *Trip::KINDS ] } }
    Trip.last
  end

  test "home page renders" do
    get root_path
    assert_response :success
    assert_select "h2", "Start a trip"
  end

  test "create a trip, claim a meal and see it on the board" do
    trip = create_trip
    assert_redirected_to trip_path(trip)
    follow_redirect!
    assert_select ".tally b", "0 of 8"
    assert_select "meta[property='og:title'][content=?]", "Lake weekend · Pick a meal"
    assert_select "meta[property='og:description'][content*=?]", "8 of 8 meals still open"
    assert_select "meta[property='og:image'][content$=?]", "/og-image.png"
    assert_select "nav.tabbar a", 3
    assert_select ".meal.open", 8

    get new_trip_meal_path(trip, date: "2026-12-03", kind: "dinner")
    assert_response :success
    post trip_meals_path(trip), params: { meal: { date: "2026-12-03", kind: "dinner", cook: "Kim", dish: "Taco bar",
                                                  ingredients_text: "tortillas, beans" } }
    follow_redirect!
    assert_select ".tally b", "1 of 8"
    assert_select ".dish", "Taco bar"
    assert_select ".shop-group label", 2
    assert_equal "Kim", cookies[:wc_name]

    get root_path
    assert_select ".recent .mytrips a", /Lake weekend/
  end

  test "second person claiming the same meal is told who has it" do
    trip = create_trip
    trip.meals.create!(date: Date.new(2026, 12, 3), kind: "dinner", cook: "Kim")
    post trip_meals_path(trip), params: { meal: { date: "2026-12-03", kind: "dinner", cook: "Lee", dish: "Pizza", ingredients_text: "dough" } }
    assert_response :conflict
    assert_select ".warn-box", /Kim just covered Thursday dinner/
    assert_select "input[name='meal[dish]'][value=Pizza]"
    assert_select "form[action=?] input[type=submit][value=?]", merge_trip_meal_path(trip, trip.meals.sole), "Add to Kim's meal"

    post merge_trip_meal_path(trip, trip.meals.sole), params: { meal: { cook: "Lee", dish: "Pizza", ingredients_text: "dough", notes: "" } }
    meal = trip.meals.sole
    assert_equal [ "Kim", "Lee: Pizza" ], [ meal.cook, meal.notes ]
    assert_equal [ "dough" ], meal.shopping_items.map(&:name)
  end

  test "a stale edit keeps your changes and shows theirs" do
    trip = create_trip
    meal = trip.meals.create!(date: Date.new(2026, 12, 3), kind: "dinner", cook: "Kim", dish: "Tacos")
    seen = meal.lock_version
    meal.update!(dish: "Burritos")   # someone else saves first

    patch trip_meal_path(trip, meal), params: { meal: { cook: "Kim", dish: "Fajitas", lock_version: seen } }
    assert_response :conflict
    assert_select ".warn-box", /It now says: Kim, Burritos/
    assert_select "input[name='meal[dish]'][value=Fajitas]"
    assert_equal "Burritos", meal.reload.dish

    patch trip_meal_path(trip, meal), params: { meal: { cook: "Kim", dish: "Fajitas", lock_version: meal.lock_version } }
    assert_equal "Fajitas", meal.reload.dish
  end

  test "invalid trip shows errors" do
    post trips_path, params: { trip: { name: "", start_date: "2026-12-06", end_date: "2026-12-03", meal_kinds_list: [ "" ] } }
    assert_response :unprocessable_entity
    assert_select ".errors"
  end

  test "meal form opens as a sheet from the trip page and as a page on its own" do
    trip = create_trip
    get new_trip_meal_path(trip, date: "2026-12-03", kind: "dinner"), headers: { "Turbo-Frame" => "modal" }
    assert_select "turbo-frame#modal dialog.sheet form[data-turbo-frame=_top]"
    assert_select "dialog.sheet .sheet-close[aria-label=Close]"

    get new_trip_meal_path(trip, date: "2026-12-03", kind: "dinner")
    assert_select "dialog.sheet", 0
    assert_select "a.back-link[href=?]", trip_path(trip, anchor: "2026-12-03-dinner"), text: /Lake weekend/
  end

  test "notes and text list open as sheets" do
    trip = create_trip
    get trip_notes_path(trip), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog.sheet h1#sheet-title", /house notes/
    get trip_shopping_list_path(trip), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog.sheet pre.plain-list"
  end

  test "claims can carry a name from the name sheet" do
    trip = create_trip
    meal = trip.meals.create!(date: Date.new(2026, 12, 3), kind: "dinner", cook: "Kim")
    get trip_who_path(trip, for: "cleanup", meal_id: meal.id)
    assert_select "form[action=?]", cleanup_trip_meal_path(trip, meal)
    post cleanup_trip_meal_path(trip, meal), params: { name: "Joe" }
    assert_equal "Joe", meal.reload.cleanup
    assert_equal "Joe", cookies[:wc_name]
  end

  test "giving up a meal can be undone, ticks included" do
    trip = create_trip
    meal = trip.meals.create!(date: Date.new(2026, 12, 3), kind: "dinner", cook: "Kim", dish: "Tacos", ingredients_text: "beans, cheese")
    meal.shopping_items.find_by(name: "beans").update!(done: true)

    delete trip_meal_path(trip, meal)
    follow_redirect!
    assert_empty trip.meals.reload
    token = css_select("#flash p[data-undo-token]").first["data-undo-token"]
    assert_select "#flash p", /Thursday dinner is open again/

    post restore_trip_meals_path(trip), params: { token: token }
    restored = trip.meals.reload.sole
    assert_equal [ "Kim", "Tacos" ], [ restored.cook, restored.dish ]
    assert_equal({ "beans" => true, "cheese" => false }, restored.shopping_items.to_h { [ it.name, it.done ] })

    post restore_trip_meals_path(trip), params: { token: token }
    follow_redirect!
    assert_select "#flash p[data-kind=alert]", /Kim has already covered Thursday dinner/
    post restore_trip_meals_path(trip), params: { token: "forged" }
    follow_redirect!
    assert_select "#flash p[data-kind=alert]", /expired/
  end

  test "trip settings change dates and ask before dropping covered meals" do
    trip = create_trip
    trip.meals.create!(date: Date.new(2026, 12, 3), kind: "dinner", cook: "Kim", dish: "Tacos")
    get trip_settings_path(trip), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog.sheet h1#sheet-title", "Edit trip"

    patch trip_settings_path(trip), params: { trip: { name: "Lake weekend!", start_date: "2026-12-04", end_date: "2026-12-06",
                                                    first_meal: "breakfast", last_meal: "breakfast", meal_kinds_list: Trip::KINDS } }
    assert_response :unprocessable_entity
    assert_select ".dropped li", /Thursday dinner.*Tacos, Kim/
    assert_equal Date.new(2026, 12, 3), trip.reload.start_date

    patch trip_settings_path(trip), params: { confirm_drop: "1", trip: { name: "Lake weekend!", start_date: "2026-12-04", end_date: "2026-12-06",
                                                                       first_meal: "breakfast", last_meal: "breakfast", meal_kinds_list: Trip::KINDS } }
    follow_redirect!
    assert_select "#flash p", "Trip updated. 1 meal was removed."
    assert_equal [ "Lake weekend!", Date.new(2026, 12, 4), 0 ], [ trip.reload.name, trip.start_date, trip.meals.count ]
    assert_select ".tally b", "0 of 7"
  end

  test "unknown trip is a 404" do
    get trip_path(trip_token: "nope")
    assert_response :not_found
  end

  test "staples, shopping ticks, cleanup and notes" do
    trip = create_trip
    meal = trip.meals.create!(date: Date.new(2026, 12, 3), kind: "dinner", cook: "Kim", ingredients_text: "beans")
    post cleanup_trip_meal_path(trip, meal), params: { name: "Lee" }
    assert_equal "Lee", meal.reload.cleanup

    patch trip_shopping_item_path(trip, meal.shopping_items.first), params: { done: "1" }
    assert meal.shopping_items.first.reload.done

    post trip_staples_path(trip), params: { staple: { item: "Coffee", who: "" } }
    follow_redirect!
    assert_select "#flash p", /Coffee added/
    staple = trip.staples.sole
    patch trip_staple_path(trip, staple), params: { claim: 1 }
    assert_equal "Lee", staple.reload.who
    follow_redirect!
    assert_select ".staple .who", "You're bringing it"
    assert_select ".staple button", "I can't bring it"

    patch trip_staple_path(trip, staple), params: { unclaim: 1 }
    assert_nil staple.reload.who
    patch trip_staple_path(trip, staple), params: { claim: 1 }

    patch trip_notes_path(trip), params: { trip: { notes: "Sam: no nuts" } }
    assert_equal "Sam: no nuts", trip.reload.notes

    get trip_shopping_list_path(trip)
    assert_select "pre", /Coffee \(Lee\)/

    delete trip_staple_path(trip, staple)
    assert_empty trip.staples.reload
  end

  test "another trip's items can't be changed" do
    a = create_trip
    b = create_trip
    item = a.meals.create!(date: Date.new(2026, 12, 3), kind: "dinner", cook: "Kim", ingredients_text: "beans").shopping_items.first
    patch trip_shopping_item_path(b, item), params: { done: "1" }
    assert_response :not_found
    refute item.reload.done
  end
end
