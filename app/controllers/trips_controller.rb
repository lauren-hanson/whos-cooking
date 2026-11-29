class TripsController < ApplicationController
  before_action :set_trip, only: [ :show, :edit, :update, :shopping_list, :settings, :update_settings ]
  rate_limit to: 10, within: 10.minutes, only: :create, with: -> { redirect_to root_path, alert: "Too many trips created. Try again in a few minutes." }

  def new
    thursday = Date.current.next_occurring(:thursday)
    @trip = Trip.new(start_date: thursday, end_date: thursday + 3, first_meal: "dinner", last_meal: "breakfast")
    @recent_trips = recent_trips
  end

  def create
    @trip = Trip.new(trip_params)
    if @trip.save
      remember_trip(@trip)
      redirect_to trip_path(@trip), notice: "Trip created. Tap Share to send the link to your group."
    else
      @recent_trips = recent_trips
      render :new, status: :unprocessable_entity
    end
  end

  def show
    remember_trip(@trip)
  end

  def edit
  end

  def update
    if @trip.update(params.expect(trip: [ :notes ]))
      redirect_to trip_path(@trip), notice: "Notes saved."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def shopping_list
  end

  def settings
  end

  # Change name, dates or meals. If that drops meals people already covered,
  # list them and ask before removing anything.
  def update_settings
    @trip.assign_attributes(trip_params)
    @dropped = @trip.meals.reject { @trip.slot?(it.date, it.kind) }.sort_by { [ it.date, Trip::KINDS.index(it.kind) ] }
    if @trip.invalid? || (@dropped.any? && params[:confirm_drop] != "1")
      return render :settings, status: :unprocessable_entity
    end

    Trip.transaction do
      @dropped.each(&:destroy!)
      @trip.save!
    end
    removed = @dropped.any? ? " #{@dropped.size} #{@dropped.size == 1 ? "meal was" : "meals were"} removed." : ""
    redirect_to trip_path(@trip), notice: "Trip updated.#{removed}"
  end

  private
    def trip_params
      params.expect(trip: [ :name, :start_date, :end_date, :first_meal, :last_meal, meal_kinds_list: [] ])
    end
end
