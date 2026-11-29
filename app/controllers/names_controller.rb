class NamesController < ApplicationController
  before_action :set_trip, only: :new

  # "What's your name?" sheet for a one-tap claim made before a name is saved.
  # Its form posts straight to the claim, so the name and the claim happen together.
  def new
    case params[:for]
    when "cleanup"
      meal = @trip.meals.find(params[:meal_id])
      @purpose = "so everyone knows you're on cleanup for #{meal.title}"
      @action_label = "I'll clean up"
      @url = cleanup_trip_meal_path(@trip, meal)
      @method = :post
      @back = trip_path(@trip, anchor: meal.slot_key)
    when "supply"
      staple = @trip.staples.find(params[:staple_id])
      @purpose = "so everyone knows you're bringing #{staple.item.downcase}"
      @action_label = "I'll bring it"
      @url = trip_staple_path(@trip, staple, claim: 1)
      @method = :patch
      @back = trip_path(@trip, anchor: "supplies")
    else
      redirect_to trip_path(@trip)
    end
  end
end
