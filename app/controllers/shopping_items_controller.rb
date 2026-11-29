class ShoppingItemsController < ApplicationController
  before_action :set_trip

  def update
    item = ShoppingItem.joins(:meal).where(meals: { trip_id: @trip.id }).find(params[:id])
    item.update!(done: params[:done] == "1")
    redirect_back_or_to trip_path(@trip, anchor: "shopping")
  end
end
