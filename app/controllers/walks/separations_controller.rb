# "Não é esta caminhada": solta a atividade do Strava e a importa como caminhada nova.
class Walks::SeparationsController < ApplicationController
  include ProgressRedirect

  class NotConnected < StandardError; end

  def create
    walk = Current.user.walks.find(params[:walk_id])
    return redirect_to edit_walk_path(walk) unless walk.strava_linked?

    activity = fetch_activity(walk.strava_activity_id)
    Strava::Importer.new(Current.user, client: strava_client).separate(walk, activity)
    redirect_to_celebration_or walks_path_for(walk), notice: "Caminhadas separadas."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to edit_walk_path(walk), alert: "Não deu pra separar: #{error.record.errors.full_messages.to_sentence}"
  rescue NotConnected
    redirect_to edit_walk_path(walk), alert: "Conecte o Strava para separar."
  rescue Strava::Error => error
    Rails.logger.warn("Strava: separação falhou (#{error.class}: #{error.message})")
    Current.user.strava_connection.forget_refused_access if error.is_a?(Strava::Unauthorized)
    redirect_to edit_walk_path(walk), alert: failure_alert
  end

  private
    def strava_client = Strava::Client.test_double || Strava::Client.new

    def fetch_activity(activity_id)
      connection = Current.user.strava_connection or raise NotConnected
      strava_client.activity(connection.fresh_access_token(strava_client), activity_id)
    end

    # Acesso recusado apaga a conexão, como na busca.
    def failure_alert
      Current.user.strava_connection.destroyed? ? "O Strava recusou o acesso. Conecte de novo." : "Não deu pra falar com o Strava agora."
    end
end
