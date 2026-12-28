class PhasesController < ApplicationController
  include CelebrationRedirect

  before_action :celebrate_first

  def show
    @journey = Current.user.journey
    @level = @journey.level
    @week = @journey.current_week
    @week_progress = @journey.week_progress(@week) if @week
    @stairs = @week ? @week.stairs? : @journey.current_phase.boss&.climb?
    @mission_goal = Current.user.missions.find_by(date: Date.current)&.goal_km || Current.user.daily_goal_km
    @walked_today = Current.user.walks.where(walked_on: Date.current).sum(:km)
  end
end
