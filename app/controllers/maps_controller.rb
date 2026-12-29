class MapsController < ApplicationController
  def show
    @journey = Current.user.journey
    @landmark = @journey.world.landmark(params[:place])
  end
end
