class CelebrationsController < ApplicationController
  # O aviso da caminhada espera pela Semana, que vem depois da festa.
  before_action -> { flash.keep }

  def show
    @achievements = Current.user.pending_achievements
    @journey = Current.user.journey

    if @achievements.empty?
      redirect_to root_path
    end
  end

  def create
    Current.user.celebrate(params[:keys])
    redirect_to root_path
  end
end
