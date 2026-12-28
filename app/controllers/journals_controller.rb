class JournalsController < ApplicationController
  def show
    @journey = Current.user.journey
    @missions_done = @journey.accomplished_missions.count
  end
end
