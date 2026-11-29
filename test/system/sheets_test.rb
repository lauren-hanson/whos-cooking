require "application_system_test_case"

class SheetsTest < ApplicationSystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 390, 844 ]

  setup do
    @trip = Trip.create!(name: "Lake weekend", start_date: Date.new(2026, 12, 3), end_date: Date.new(2026, 12, 6),
                         first_meal: "dinner", last_meal: "breakfast", meal_kinds_list: Trip::KINDS)
  end

  test "cover a meal in a sheet without leaving the trip" do
    visit trip_path(@trip)
    pick_day "Fri"
    within(:id, "2026-12-04-lunch") { click_on "I'll cover this" }

    assert_selector "dialog.sheet[open]"
    assert_current_path trip_path(@trip)
    within "dialog.sheet" do
      fill_in "Who's covering it", with: "Kim"
      fill_in "What's the plan", with: "Bagels from town"
      click_on "Save meal"
    end

    assert_no_selector "dialog.sheet[open]"
    assert_selector ".toast[role=status]", text: "Friday lunch is yours"
    within(:id, "2026-12-04-lunch") { assert_text "Bagels from town" }
    assert_selector ".tally b", text: "1 of 8"
  end

  test "close a sheet with the X, Cancel, Escape and the backdrop" do
    visit trip_path(@trip)
    pick_day "Sat"

    within(:id, "2026-12-05-dinner") { click_on "I'll cover this" }
    find("dialog.sheet[open] .sheet-close").click
    assert_no_selector "dialog.sheet[open]"

    within(:id, "2026-12-05-dinner") { click_on "I'll cover this" }
    within("dialog.sheet[open]") { click_on "Cancel" }
    assert_no_selector "dialog.sheet[open]"

    within(:id, "2026-12-05-dinner") { click_on "I'll cover this" }
    find("dialog.sheet[open]").send_keys(:escape)
    assert_no_selector "dialog.sheet[open]"

    within(".tabbar") { click_on "Shopping" }
    click_on "Copy as text"
    assert_selector "dialog.sheet[open] pre.plain-list"
    page.driver.browser.action.move_to_location(10, 10).click.perform
    assert_no_selector "dialog.sheet[open]"

    assert_current_path trip_path(@trip)
    within(".tabbar") { click_on "Meals" }
    assert_selector ".meal.open", count: 3
  end

  test "week strip shows one day at a time with a dot per meal" do
    @trip.meals.create!(date: Date.new(2026, 12, 3), kind: "dinner", cook: "Kim")
    visit trip_path(@trip)
    assert_selector ".day-tab", count: 4
    assert_selector ".day-tab[aria-selected=true]", text: /fri/i   # first day with an open meal
    assert_selector "#tab-2026-12-03 .dot.on", count: 1
    assert_selector ".day.is-active", count: 1
    assert_selector ".meal", visible: true, count: 3

    pick_day "Sun"
    assert_selector ".meal", visible: true, count: 1
    find(".day-tab[aria-selected=true]").send_keys(:left)
    assert_selector ".day-tab[aria-selected=true]", text: /sat/i
  end

  test "a one-tap claim without a saved name asks for it and finishes the claim" do
    @trip.meals.create!(date: Date.new(2026, 12, 3), kind: "dinner", cook: "Kim")
    visit trip_path(@trip)
    pick_day "Thu"
    within(:id, "2026-12-03-dinner") { click_on "I'll clean up" }
    within "dialog.sheet[open]" do
      assert_text "What's your name?"
      fill_in "Your name", with: "Joe"
      click_on "I'll clean up"
    end
    assert_no_selector "dialog.sheet[open]"
    assert_selector ".toast", text: "You're on cleanup for Thursday dinner. Thanks, Joe!"
    within(:id, "2026-12-03-dinner") { assert_text "Joe" }
    within(:id, "2026-12-03-dinner") { assert_no_button "I'll clean up" }
  end

  test "the tab bar switches between meals, shopping and supplies on phones" do
    @trip.staples.create!(item: "Coffee")
    visit trip_path(@trip)
    assert_selector ".tabbar a[aria-current=page]", text: "Meals"
    assert_selector "#notes", text: /allergies & house notes/i
    assert_no_selector "#supplies", visible: true

    within(".tabbar") { click_on "Supplies" }
    assert_selector "#supplies", visible: true, text: "Coffee"
    assert_no_selector ".daystrip", visible: true
    assert_selector ".tabbar a[aria-current=page]", text: "Supplies"

    within(:id, "supplies") { click_on "I'll bring it" }
    within("dialog.sheet[open]") { fill_in "Your name", with: "Joe"; click_on "I'll bring it" }
    assert_selector ".toast", text: "You're bringing coffee. Thanks, Joe!"
    assert_selector "#supplies", visible: true, text: "You're bringing it"

    within(".tabbar") { click_on "Shopping" }
    assert_selector "#shopping", visible: true, text: "Shopping list"
  end

  test "give up a meal, then undo it from the toast" do
    @trip.meals.create!(date: Date.new(2026, 12, 3), kind: "dinner", cook: "Kim", dish: "Taco bar", ingredients_text: "beans")
    visit trip_path(@trip)
    pick_day "Thu"
    within(:id, "2026-12-03-dinner") { click_on "Edit" }
    accept_confirm(/Give up Thursday dinner\? Kim's plan/) { click_on "Give up this meal" }

    within(:id, "2026-12-03-dinner") { assert_text "I'll cover this" }
    within(".toast") { click_on "Undo" }

    assert_selector ".toast", text: "Thursday dinner is back with Kim."
    within(:id, "2026-12-03-dinner") { assert_text "Taco bar" }
  end

  test "someone covers the meal while you type: your plan is kept and can be added to theirs" do
    visit trip_path(@trip)
    pick_day "Sat"
    within(:id, "2026-12-05-lunch") { click_on "I'll cover this" }
    within("dialog.sheet[open]") do
      fill_in "Who's covering it", with: "Lee"
      fill_in "What's the plan", with: "Sandwiches"
    end

    @trip.meals.create!(date: Date.new(2026, 12, 5), kind: "lunch", cook: "Kim", dish: "Soup")  # meanwhile, Kim
    assert_selector "dialog.sheet[open]"   # a live refresh doesn't close the open sheet
    within("dialog.sheet[open]") { click_on "Save meal" }

    assert_text "Kim just covered Saturday lunch (Soup)"
    assert_field "What's the plan", with: "Sandwiches"
    click_on "Add to Kim's meal"
    assert_selector ".toast", text: "Added your plan to Kim's Saturday lunch."
    within(:id, "2026-12-05-lunch") { assert_text "Lee: Sandwiches" }
  end

  test "the phone's Back closes a sheet instead of leaving the trip" do
    visit root_path
    visit trip_path(@trip)
    pick_day "Fri"
    within(:id, "2026-12-04-dinner") { click_on "I'll cover this" }
    assert_selector "dialog.sheet[open]"

    page.go_back
    assert_no_selector "dialog.sheet[open]"
    assert_current_path trip_path(@trip)
    assert_selector ".day-tab[aria-selected=true]", text: /fri/i

    # Closing with the X removes the sheet's history entry: Back now leaves the trip.
    within(:id, "2026-12-04-dinner") { click_on "I'll cover this" }
    find("dialog.sheet[open] .sheet-close").click
    assert_no_selector "dialog.sheet[open]"
    page.go_back
    assert_current_path root_path
  end

  test "after saving in a sheet, Back leaves the trip instead of showing a stale copy" do
    visit root_path
    visit trip_path(@trip)
    pick_day "Fri"
    within(:id, "2026-12-04-dinner") { click_on "I'll cover this" }
    within("dialog.sheet[open]") { fill_in "Who's covering it", with: "Kim"; fill_in "What's the plan", with: "Chili"; click_on "Save meal" }
    assert_selector ".toast", text: "Friday dinner is yours"
    page.go_back
    assert_current_path root_path
  end

  private
    def pick_day(dow)
      find(".day-tab", text: /#{dow}/i).click
      assert_selector ".day-tab[aria-selected=true]", text: /#{dow}/i
    end

  test "editing notes in a sheet" do
    visit trip_path(@trip)
    find("#notes").click
    within("dialog.sheet") do
      fill_in "Notes for everyone planning a meal", with: "Sam: no nuts"
      click_on "Save notes"
    end
    assert_no_selector "dialog.sheet[open]"
    within("#notes") { assert_text "Sam: no nuts" }
  end
end
