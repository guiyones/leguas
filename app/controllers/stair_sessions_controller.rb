class StairSessionsController < ApplicationController
  include ProgressRedirect

  before_action :set_stair_session, only: %i[ edit update destroy ]

  def new
    @stair_session = Current.user.stair_sessions.new(climbed_on: Date.current)
  end

  def create
    Current.user.assign_attributes(stair_steps_params)
    @stair_session = Current.user.stair_sessions.new(stair_session_params)

    if @stair_session.save_with_user
      redirect_to_celebration_or root_path, notice: "Subida registrada."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    Current.user.assign_attributes(stair_steps_params)
    @stair_session.assign_attributes(stair_session_params)

    if @stair_session.save_with_user
      redirect_to_celebration_or walks_path_for(@stair_session), notice: "Subida atualizada."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    list_path = walks_path_for(@stair_session)
    @stair_session.destroy
    redirect_to list_path, notice: "Subida removida."
  end

  private
    def set_stair_session
      @stair_session = Current.user.stair_sessions.find(params[:id])
    end

    def stair_session_params
      params.expect(stair_session: [ :climbs, :climbed_on, :load_kg, :note ])
    end

    # O campo é opcional, e o parâmetro user pode vir como qualquer coisa, não só um hash.
    def stair_steps_params
      params[:user].try(:permit, :stair_steps) || {}
    end
end
