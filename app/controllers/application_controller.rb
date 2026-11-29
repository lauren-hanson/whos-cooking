class ApplicationController < ActionController::Base
  helper_method :my_name

  private
    # The viewer's name, remembered in a cookie so forms fill themselves in.
    def my_name
      cookies[:wc_name].to_s.first(60)
    end

    # A one-tap claim can carry the viewer's name (from the "What's your name?" sheet).
    def take_name_from_params
      remember_name(params[:name]) if params[:name].present?
    end

    def remember_name(name)
      name = name.to_s.strip.first(60)
      cookies.permanent[:wc_name] = name if name.present?
    end

    def remember_trip(trip)
      tokens = [ trip.token, *(recent_trip_tokens - [ trip.token ]) ].first(12)
      cookies.permanent.signed[:wc_trips] = tokens.join(",")
    end

    def recent_trips
      tokens = recent_trip_tokens
      Trip.where(token: tokens).sort_by { |t| tokens.index(t.token) }
    end

    def recent_trip_tokens
      cookies.signed[:wc_trips].to_s.split(",").grep(/\A[A-Za-z0-9]+\z/)
    end

    def set_trip
      @trip = Trip.find_by!(token: params[:trip_token])
    end
end
