class DashboardsController < ApplicationController
  include CelebrationRedirect

  before_action :celebrate_first

  def show
    @journey = Current.user.journey
    @week = @journey.current_week
    @week_progress = @journey.week_progress(@week) if @week
  end
end
