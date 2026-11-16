# "Não é esta caminhada": solta a atividade do Strava e a importa como caminhada nova.
class Walks::SeparationsController < ApplicationController
  include ProgressRedirect

  def create
    walk = Current.user.walks.find(params[:walk_id])
    return redirect_to edit_walk_path(walk) unless walk.strava?

    activity = fetch_activity(walk.strava_activity_id)
    separate(walk, activity)
    redirect_to_celebration_or walks_path, notice: "Caminhadas separadas."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to edit_walk_path(walk), alert: "Não deu pra separar: #{error.record.errors.full_messages.to_sentence}"
  rescue Strava::Error
    redirect_to edit_walk_path(walk), alert: "Não deu pra falar com o Strava agora."
  end

  private
    def strava_client = Strava::Client.test_double || Strava::Client.new

    def fetch_activity(activity_id)
      connection = Current.user.strava_connection or raise Strava::Error, "Strava desconectado"
      strava_client.activity(connection.fresh_access_token(strava_client), activity_id)
    end

    def separate(walk, activity)
      Walk.transaction do
        walk.update!(strava_activity_id: nil, trace: nil)
        Strava::Importer.new(Current.user, client: strava_client).import_separately(activity)
      end
    end
end
