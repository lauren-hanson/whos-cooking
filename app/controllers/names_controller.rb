class NamesController < ApplicationController
  def update
    name = params[:name].to_s.strip
    if name.present?
      remember_name(name)
    else
      cookies.delete(:wc_name)
    end
    redirect_back_or_to root_path
  end
end
