module TripsHelper
  def day_name(date) = date.strftime("%A")
  def short_date(date) = date.strftime("%b %-d")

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
      lines << "" << "Staples"
      staples.each { |s| lines << "- #{s.item}#{" (#{s.who})" if s.who.present?}" }
    end
    lines.size > 1 ? lines.join("\n") : "Nothing on the list yet."
  end

  def safe_recipe_url(meal)
    meal.recipe_url if meal.recipe_url.to_s.match?(%r{\Ahttps?://\S+\z})
  end
end
