# A peregrinação do endereço, em ?pilgrimage=chave, ou a do momento, sem ela.
# Uma chave desconhecida volta à tela sem o parâmetro.
module ChosenPilgrimage
  extend ActiveSupport::Concern

  private
    def set_world
      @world = params.key?(:pilgrimage) ? World.find(params[:pilgrimage]) : World.current

      redirect_to url_for(only_path: true) unless @world
    end
end
