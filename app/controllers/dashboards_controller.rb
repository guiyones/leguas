class DashboardsController < ApplicationController
  include CelebrationRedirect

  celebrate_first

  def show
    @journey = Current.user.journey
    @week = @journey.current_week
    @week_progress = @journey.week_progress(@week) if @week
  end
end
