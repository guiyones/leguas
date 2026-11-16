# Acrescenta a linha do Léguas na descrição da atividade no Strava.
# Falha aqui nunca desfaz nada no jogo: tenta de novo e desiste em silêncio.
class Strava::WriteBackJob < ApplicationJob
  class_attribute :client

  # Unauthorized é um Strava::Error; o handler declarado por último vence, então discard_on vem depois.
  retry_on Strava::Error, wait: :polynomially_longer, attempts: 3
  discard_on Strava::Unauthorized

  def perform(user, activity_id, line)
    connection = user.strava_connection
    return unless connection&.can_write?

    api = client || Strava::Client.new
    token = connection.fresh_access_token(api)
    description = api.activity(token, activity_id)["description"]
    api.update_description(token, activity_id, Strava::GameLine.merge(description, line))
  end
end
