class MapsController < ApplicationController
  def show
    @journey = Current.user.journey
    @place = @journey.world.place(params[:place]) || @journey.current_place
  end
end
