class WalksController < ApplicationController
  include ProgressRedirect

  before_action :set_walk, only: %i[ edit update destroy ]

  def index
    @history = Current.user.walk_history

    if params[:others]
      render :others
    end
  end

  def new
    @walk = Current.user.walks.new(walked_on: Date.current)
  end

  def create
    @walk = Current.user.walks.new(walk_params)

    if @walk.save
      redirect_to_celebration_or root_path, notice: "Caminhada registrada."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @walk.update(update_params)
      redirect_to_celebration_or walks_path_for(@walk), notice: "Caminhada atualizada."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    list_path = walks_path_for(@walk)
    @walk.destroy
    redirect_to list_path, notice: "Caminhada removida."
  end

  private
    def set_walk
      @walk = Current.user.walks.find(params[:id])
    end

    # Km, data e tempo de uma caminhada do Strava vêm da atividade.
    def update_params
      return walk_params unless @walk.strava?

      walk_params.except(:km, :walked_on, :duration_hours, :duration_minutes, :duration_seconds)
    end

    def walk_params
      params.expect(walk: [ :km, :walked_on, :load_kg, :note, :duration_hours, :duration_minutes, :duration_seconds, :steps, :elevation_gain_m, :route_id ])
    end
end
