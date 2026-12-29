class Strava::AuthorizationsController < ApplicationController
  include ProgressRedirect

  def show
    expected_state = session.delete(:strava_state)

    if params[:state].blank? || params[:state] != expected_state || params[:error].present?
      redirect_to root_path, alert: "Não deu pra conectar com o Strava."
    elsif !params[:scope].to_s.split(",").include?(Strava::Client::SCOPE)
      redirect_to root_path, alert: "O Rumo precisa ler suas atividades."
    else
      connect_and_sync
    end
  end

  private
    def connect_and_sync
      client = Strava::Client.test_double || Strava::Client.new
      connection = Strava::Connection.connect!(Current.user, code: params[:code], scopes: params[:scope], client:)
      result = connection.sync!(client:, force: true)

      redirect_to_celebration_or root_path, notice: notice_for(result)
    rescue Strava::Error => error
      Rails.logger.warn("Strava: conexão falhou (#{error.class}: #{error.message})")
      redirect_to root_path, alert: "Não deu pra conectar com o Strava."
    end

    def notice_for(result)
      return "Strava conectado." if result.nil? || result.empty?

      linked = count(result.linked.size, "caminhada ligada", "caminhadas ligadas")
      imported = count(result.imported.size, "importada", "importadas")

      if linked && imported then "#{linked} ao Strava, #{imported}"
      elsif linked then "#{linked} ao Strava"
      else "#{count(result.imported.size, "caminhada importada", "caminhadas importadas")} do Strava"
      end
    end

    def count(number, one, many) = ("#{number} #{number == 1 ? one : many}" if number > 0)
end
