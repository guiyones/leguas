class MapsController < ApplicationController
  def show
    @journey = Current.user.journey
    @place = @journey.world.place(params[:place]) || @journey.next_stop
  end
end
