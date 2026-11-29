class MealsController < ApplicationController
  before_action :set_trip
  before_action :set_meal, only: [ :edit, :update, :destroy, :cleanup ]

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
    elsif (existing = @trip.meals.find_by(date: @meal.date, kind: @meal.kind))
      redirect_to trip_path(@trip, anchor: existing.slot_key), alert: "#{existing.cook} just claimed that meal."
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
      params.expect(meal: [ :date, :kind, :cook, :dish, :ingredients_text, :notes ])
    end
end
