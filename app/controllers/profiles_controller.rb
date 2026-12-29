# A conta fica em Caminhadas: o nome recusado volta na mesma tela.
class ProfilesController < ApplicationController
  def update
    Current.user.assign_attributes(params.expect(user: [ :name ]))

    if Current.user.save(context: :traveler)
      redirect_to walks_path, notice: "Nome atualizado."
    else
      @history = Current.user.walk_history
      render "walks/index", status: :unprocessable_entity
    end
  end
end
