# "Não é esta caminhada": solta a atividade do Strava e a importa como caminhada nova.
class Walks::SeparationsController < ApplicationController
  include ProgressRedirect

  class NotConnected < StandardError; end

  def create
    walk = Current.user.walks.find(params[:walk_id])
    return redirect_to edit_walk_path(walk) unless walk.strava_linked?

    activity = fetch_activity(walk.strava_activity_id)
    separate(walk, activity)
    redirect_to_celebration_or walks_path_for(walk), notice: "Caminhadas separadas."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to edit_walk_path(walk), alert: "Não deu pra separar: #{error.record.errors.full_messages.to_sentence}"
  rescue NotConnected
    redirect_to edit_walk_path(walk), alert: "Conecte o Strava para separar."
  rescue Strava::Error => error
    Rails.logger.warn("Strava: separação falhou (#{error.class}: #{error.message})")
    redirect_to edit_walk_path(walk), alert: failure_alert(error)
  end

  private
    def strava_client = Strava::Client.test_double || Strava::Client.new

    def fetch_activity(activity_id)
      connection = Current.user.strava_connection or raise NotConnected
      strava_client.activity(connection.fresh_access_token(strava_client), activity_id)
    end

    # Como na busca: acesso recusado apaga a conexão, e a mensagem pede para conectar de novo.
    def failure_alert(error)
      if error.is_a?(Strava::Unauthorized) && Current.user.strava_connection.forget_refused_access
        "O Strava recusou o acesso. Conecte de novo."
      else
        "Não deu pra falar com o Strava agora."
      end
    end

    # O tempo e a subida que a manual ganhou ao ser ligada. Os digitados à mão ficam.
    def borrowed(walk, activity)
      Strava::Importer.attributes_for(activity).slice(:duration_s, :elevation_gain_m)
        .select { |name, value| walk[name] == value }.transform_values { nil }
    end

    def separate(walk, activity)
      Walk.transaction do
        walk.update!(strava_activity_id: nil, strava_linked: false, trace: nil, **borrowed(walk, activity))
        Strava::Importer.new(Current.user, client: strava_client).import_separately(activity)
      end
    end
end
