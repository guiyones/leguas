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

      if celebrating? || xp_changed?(xp_before)
        flash[:notice] = progress_notice(xp_before, Current.user.journey.xp)
        celebrating? ? celebration_path : (request.referer || phase_path)
      else
        flash[:notice] = linked_notice(result)
        nil
      end
    end

    def redirect_after_sync(result, xp_before)
      if result.nil?
        redirect_to menu_path, notice: "Nada novo no Strava."
      elsif celebrating? || xp_changed?(xp_before)
        redirect_to_celebration_or menu_path, notice: progress_notice(xp_before, Current.user.journey.xp)
      else
        redirect_to menu_path, notice: linked_notice(result)
      end
    end

    def celebrating? = Current.user.next_celebration_key.present?

    def xp_changed?(xp_before) = Current.user.journey.xp != xp_before

    def linked_notice(result)
      result.linked.one? ? "Caminhada ligada ao Strava." : "Caminhadas ligadas ao Strava."
    end
end
