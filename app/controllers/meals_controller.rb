class MealsController < ApplicationController
  before_action :set_trip
  before_action :set_meal, only: [ :edit, :update, :destroy, :cleanup, :merge ]

  def new
    date = Date.iso8601(params[:date].to_s) rescue nil
    return redirect_to(trip_path(@trip), alert: "That meal isn't part of this trip.") unless date && @trip.slot?(date, params[:kind])

    if (existing = @trip.meals.find_by(date:, kind: params[:kind]))
      return redirect_to edit_trip_meal_path(@trip, existing)
    end
    @meal = @trip.meals.new(date:, kind: params[:kind], cook: my_name)
  end

  def create
    @meal = @trip.meals.new(meal_params)
    if @meal.save
      remember_name(@meal.cook)
      redirect_to trip_path(@trip, anchor: @meal.slot_key), notice: "#{@meal.title} is yours. Thanks, #{@meal.cook}!"
    elsif (@taken_by = @trip.meals.find_by(date: @meal.date, kind: @meal.kind))
      # Someone covered it while this person was typing: keep their plan on screen
      # and offer to add it to the other meal instead of throwing it away.
      render :new, status: :conflict
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @meal.update(meal_params.except(:date, :kind))
      remember_name(@meal.cook) if @meal.cook.casecmp?(my_name) || my_name.blank?
      redirect_to trip_path(@trip, anchor: @meal.slot_key), notice: "#{@meal.title} saved."
    else
      render :edit, status: :unprocessable_entity
    end
  rescue ActiveRecord::StaleObjectError
    # Someone else saved this meal while this person was editing. Show what they
    # changed, keep this person's edits in the form, and let a second save win.
    @theirs = @meal.reload.dup
    @meal.assign_attributes(meal_params.except(:date, :kind, :lock_version))
    render :edit, status: :conflict
  end

  # Add a plan to a meal someone else already covers, as a note plus things to buy.
  def merge
    plan = params.expect(meal: [ :cook, :dish, :ingredients_text, :notes ])
    who = plan[:cook].to_s.strip.presence || my_name.presence || "Someone"
    line = [ plan[:dish].to_s.strip.presence, plan[:notes].to_s.strip.presence ].compact.join(". ")
    @meal.notes = [ @meal.notes.presence, "#{who}: #{line.presence || "wants to help"}" ].compact.join("\n").first(1000)
    extra = plan[:ingredients_text].to_s.strip
    @meal.ingredients_text = [ @meal.ingredients_text, extra ].reject(&:blank?).join("\n") if extra.present?
    @meal.save!
    remember_name(who) if my_name.blank? && who != "Someone"
    redirect_to trip_path(@trip, anchor: @meal.slot_key), notice: "Added your plan to #{@meal.cook}'s #{@meal.title}."
  end

  def destroy
    token = undo_verifier.generate(@meal.undo_snapshot, expires_in: 10.minutes)
    @meal.destroy
    flash[:undo] = { "message" => "#{@meal.title.capitalize} is open again.", "url" => restore_trip_meals_path(@trip), "token" => token }
    redirect_to trip_path(@trip, anchor: @meal.slot_key)
  end

  # Undo "Give up this meal": put the meal back exactly as it was, if nobody took it meanwhile.
  def restore
    snapshot = undo_verifier.verified(params[:token].to_s)
    return redirect_to(trip_path(@trip), alert: "That undo has expired.") unless snapshot && snapshot["trip_id"] == @trip.id

    meal = Meal.from_undo_snapshot(@trip, snapshot)
    if (existing = @trip.meals.find_by(date: meal.date, kind: meal.kind))
      redirect_to trip_path(@trip, anchor: existing.slot_key), alert: "#{existing.cook} has already covered #{existing.title}."
    elsif meal.save
      meal.restore_shopping_items(snapshot["items"])
      redirect_to trip_path(@trip, anchor: meal.slot_key), notice: "#{meal.title.capitalize} is back with #{meal.cook}."
    else
      redirect_to trip_path(@trip), alert: "That meal couldn't be restored."
    end
  end

  def cleanup
    take_name_from_params
    return redirect_to(trip_who_path(@trip, for: "cleanup", meal_id: @meal.id)) if my_name.blank?
    @meal.update!(cleanup: my_name) if @meal.cleanup.blank?
    redirect_to trip_path(@trip, anchor: @meal.slot_key), notice: "You're on cleanup for #{@meal.title}. Thanks, #{my_name}!"
  end

  private
    def undo_verifier
      Rails.application.message_verifier(:meal_undo)
    end

    def set_meal
      @meal = @trip.meals.find(params[:id])
    end

    def meal_params
      params.expect(meal: [ :date, :kind, :cook, :dish, :ingredients_text, :notes, :lock_version ])
    end
end
