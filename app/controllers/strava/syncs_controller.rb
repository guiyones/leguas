class Strava::SyncsController < ApplicationController
  include ProgressRedirect

  def create
    connection = Current.user.strava_connection
    return head :no_content unless connection

    km_before = Current.user.journey.total_km
    result = connection.sync!(client: strava_client, force: params[:force].present?)

    respond_to do |format|
      format.json { render json: { visit: visit_after(result, km_before) } }
      format.html { redirect_after_sync(result, connection) }
    end
  end

  private
    def strava_client = Strava::Client.test_double || Strava::Client.new

    def visit_after(result, km_before)
      return if result.nil? || result.empty?

      flash[:notice] = sync_notice(result)
      celebration_or(request.referer || root_path) if celebrating? || km_changed?(km_before)
    end

    def redirect_after_sync(result, connection)
      if result.nil?
        redirect_to root_path, alert: failure_alert(connection)
      elsif result.empty?
        redirect_to root_path, notice: "Nada novo no Strava."
      else
        redirect_to_celebration_or root_path, notice: sync_notice(result)
      end
    end

    # Acesso recusado apaga a conexão dentro do sync!.
    def failure_alert(connection)
      connection.destroyed? ? "O Strava recusou o acesso. Conecte de novo." : "Não deu pra falar com o Strava agora."
    end

    def km_changed?(km_before) = Current.user.journey.total_km != km_before

    # As ligadas a uma caminhada que já estava aqui não são novas.
    def sync_notice(result)
      if result.imported.any?
        result.imported.one? ? "1 caminhada nova do Strava." : "#{result.imported.size} caminhadas novas do Strava."
      else
        result.linked.one? ? "Caminhada ligada ao Strava." : "Caminhadas ligadas ao Strava."
      end
    end
end
