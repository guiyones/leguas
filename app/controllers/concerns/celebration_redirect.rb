# A comemoração pendente vem antes da página, e no fim delas a pessoa volta para a Semana.
module CelebrationRedirect
  extend ActiveSupport::Concern

  private
    def celebrate_first
      redirect_to celebration_path if celebrating?
    end

    def celebration_or(path) = celebrating? ? celebration_path : path

    def celebrating? = Current.user.next_celebration_key.present?
end
