class StaplesController < ApplicationController
  before_action :set_trip
  before_action :set_staple, only: [ :update, :destroy ]

  def create
    staple = @trip.staples.new(params.expect(staple: [ :item, :who ]))
    if staple.save
      redirect_to trip_path(@trip, anchor: "staples")
    else
      redirect_to trip_path(@trip, anchor: "staples"), alert: "Staple #{staple.errors.full_messages.to_sentence.downcase}."
    end
  end

  def update
    if params[:claim]
      return redirect_to(trip_path(@trip, anchor: "my-name-form"), alert: "Add your name at the bottom of the page first.") if my_name.blank?
      @staple.update!(who: my_name) if @staple.who.blank?
    else
      @staple.update!(done: params[:done] == "1")
    end
    redirect_to trip_path(@trip, anchor: "staples")
  end

  def destroy
    @staple.destroy
    redirect_to trip_path(@trip, anchor: "staples")
  end

  private
    def set_staple
      @staple = @trip.staples.find(params[:id])
    end
end
