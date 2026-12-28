class Strava::SyncsController < ApplicationController
  include ProgressRedirect

  def create
    connection = Current.user.strava_connection
    return head :no_content unless connection

    xp_before = Current.user.journey.xp
    result = connection.sync!(client: strava_client, force: params[:force].present?)

    respond_to do |format|
      format.json { render json: { visit: visit_after(result, xp_before) } }
      format.html { redirect_after_sync(result, connection, xp_before) }
    end
  end

  private
    def strava_client = Strava::Client.test_double || Strava::Client.new

    def visit_after(result, xp_before)
      return if result.nil? || result.empty?

      if celebrating? || xp_changed?(xp_before)
        flash[:notice] = progress_notice(xp_before, Current.user.journey.xp)
        page_after_progress
      else
        flash[:notice] = quiet_notice(result)
        nil
      end
    end

    def page_after_progress
      if celebrating?
        return_after_celebrations_to root_path
        celebration_path
      else
        request.referer || root_path
      end
    end

    def redirect_after_sync(result, connection, xp_before)
      if result.nil?
        redirect_to root_path, alert: failure_alert(connection)
      elsif result.empty?
        redirect_to root_path, notice: "Nada novo no Strava."
      elsif celebrating? || xp_changed?(xp_before)
        redirect_to_celebration_or root_path, notice: progress_notice(xp_before, Current.user.journey.xp), back_to: root_path
      else
        redirect_to root_path, notice: quiet_notice(result)
      end
    end

    # Acesso recusado apaga a conexão dentro do sync!.
    def failure_alert(connection)
      connection.destroyed? ? "O Strava recusou o acesso. Conecte de novo." : "Não deu pra falar com o Strava agora."
    end

    def xp_changed?(xp_before) = Current.user.journey.xp != xp_before

    # Sem XP nem conquista: só ligou, ou importou caminhadas de antes do começo do jogo.
    def quiet_notice(result)
      if result.imported.any?
        result.imported.one? ? "Caminhada importada do Strava." : "Caminhadas importadas do Strava."
      else
        result.linked.one? ? "Caminhada ligada ao Strava." : "Caminhadas ligadas ao Strava."
      end
    end
end
