class MenusController < ApplicationController
  def show
    @journey = Current.user.journey
    @level = @journey.level
  end
end
