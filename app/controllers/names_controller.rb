class NamesController < ApplicationController
  def update
    name = params[:name].to_s.strip
    if name.present?
      remember_name(name)
      flash[:notice] = "Saved. You're #{name.first(60)} on this phone."
    else
      cookies.delete(:wc_name)
      flash[:notice] = "Name cleared on this phone."
    end
    redirect_back_or_to root_path
  end
end
