module TripsHelper
  def day_name(date) = date.strftime("%A")
  def short_date(date) = date.strftime("%b %-d")

  # "Thursday, Dec 3 – Sunday, Dec 6 · 7 of 8 meals still open"
  def trip_preview_description(trip)
    total = trip.slots.size
    open = total - trip.covered_count
    status = open.zero? ? "All #{total} meals are covered" : "#{open} of #{total} meals still open"
    "#{trip_date_range(trip)} · #{status}. Tap to pick one."
  end

  # The day the trip view opens on: today during the trip, otherwise the first
  # day that still has an open meal, otherwise the first day.
  def default_day(trip)
    dates = trip.days.map(&:first)
    return Date.current if dates.include?(Date.current)
    open_day = trip.days.find { |_, slots| slots.any? { !trip.meals_by_slot.key?(it.key) } }
    open_day&.first || dates.first
  end

  def trip_date_range(trip)
    "#{day_name(trip.start_date)}, #{short_date(trip.start_date)} – #{day_name(trip.end_date)}, #{short_date(trip.end_date)}"
  end

  def slot_title(slot_or_meal)
    "#{day_name(slot_or_meal.date)} #{slot_or_meal.kind}"
  end

  # Plain-text shopping list, for copying into a text message.
  def shopping_list_text(trip)
    lines = [ "Shopping list: #{trip.name}" ]
    trip.slots.each do |slot|
      meal = trip.meals_by_slot[slot.key] or next
      items = meal.shopping_items.reject(&:done)
      next if items.empty?
      lines << "" << "#{slot_title(slot).capitalize} (#{meal.cook})"
      items.each { |i| lines << "- #{i.name}" }
    end
    staples = trip.staples.reject(&:done)
    if staples.any?
      lines << "" << "Group supplies"
      staples.each { |s| lines << "- #{s.item}#{" (#{s.who})" if s.who.present?}" }
    end
    lines.size > 1 ? lines.join("\n") : "Nothing on the list yet."
  end
end
