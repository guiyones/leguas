class Strava::SyncsController < ApplicationController
  include ProgressRedirect

  def create
    connection = Current.user.strava_connection
    return head :no_content unless connection

    xp_before = Current.user.journey.xp
    result = connection.sync!(client: strava_client, force: params[:force].present?)
    result = nil if result && result.linked.empty? && result.imported.empty?

    respond_to do |format|
      format.json { render json: { visit: visit_after(result, xp_before) } }
      format.html { redirect_after_sync(result, xp_before) }
    end
  end

  private
    def strava_client = Strava::Client.test_double || Strava::Client.new

    def visit_after(result, xp_before)
      return unless result

      flash[:notice] = progress_notice(xp_before, Current.user.journey.xp)
      Current.user.next_celebration_key ? celebration_path : (request.referer || phase_path)
    end

    def redirect_after_sync(result, xp_before)
      if result
        redirect_to_celebration_or menu_path, notice: progress_notice(xp_before, Current.user.journey.xp)
      else
        redirect_to menu_path, notice: "Nada novo no Strava."
      end
    end
end
