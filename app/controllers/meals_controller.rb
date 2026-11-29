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
    @meal.destroy
    redirect_to trip_path(@trip, anchor: @meal.slot_key), notice: "#{@meal.title.capitalize} is open again."
  end

  def cleanup
    return redirect_to(trip_path(@trip, anchor: "my-name-form"), alert: "Add your name at the bottom of the page first.") if my_name.blank?
    @meal.update!(cleanup: my_name) if @meal.cleanup.blank?
    redirect_to trip_path(@trip, anchor: @meal.slot_key), notice: "You're on cleanup for #{@meal.title}. Thanks, #{my_name}!"
  end

  private
    def set_meal
      @meal = @trip.meals.find(params[:id])
    end

    def meal_params
      params.expect(meal: [ :date, :kind, :cook, :dish, :ingredients_text, :notes ])
    end
end
