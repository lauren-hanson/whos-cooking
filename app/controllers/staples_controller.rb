class StaplesController < ApplicationController
  before_action :set_trip
  before_action :set_staple, only: [ :update, :destroy ]

  def create
    staple = @trip.staples.new(params.expect(staple: [ :item, :who ]))
    if staple.save
      remember_name(staple.who) if my_name.blank? && staple.who.present?
      notice = staple.who.present? ? "#{staple.item} added. #{staple.who} is bringing it." : "#{staple.item} added. Tap \u201cI'll bring it\u201d if it's you."
      redirect_to trip_path(@trip, anchor: "supplies"), notice: notice
    else
      redirect_to trip_path(@trip, anchor: "supplies"), alert: "#{staple.errors.full_messages.to_sentence}."
    end
  end

  def update
    if params[:claim]
      take_name_from_params
      return redirect_to(trip_who_path(@trip, for: "supply", staple_id: @staple.id)) if my_name.blank?
      if @staple.who.blank?
        @staple.update!(who: my_name)
        flash[:notice] = "You're bringing #{@staple.item.downcase}. Thanks, #{my_name}!"
      else
        flash[:alert] = "#{@staple.who} is already bringing #{@staple.item.downcase}."
      end
    elsif params[:unclaim]
      @staple.update!(who: nil, done: false)
      flash[:notice] = "You're off the hook for #{@staple.item.downcase}."
    else
      @staple.update!(done: params[:done] == "1")
    end
    redirect_to trip_path(@trip, anchor: "supplies")
  end

  def destroy
    @staple.destroy
    redirect_to trip_path(@trip, anchor: "supplies"), notice: "#{@staple.item} removed from the list."
  end

  private
    def set_staple
      @staple = @trip.staples.find(params[:id])
    end
end
