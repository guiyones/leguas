# A comemoração pendente vem antes da página, e no fim delas a pessoa volta para back_to.
# Sem back_to, volta para a Semana.
module CelebrationRedirect
  extend ActiveSupport::Concern

  private
    def celebrate_first
      if celebrating?
        return_after_celebrations_to request.path
        redirect_to celebration_path
      end
    end

    # O caminho a abrir: o da comemoração, já com a volta guardada, ou o pedido.
    def celebration_or(path, back_to: nil)
      if celebrating?
        return_after_celebrations_to back_to
        celebration_path
      else
        path
      end
    end

    def celebrating? = Current.user.next_celebration_key.present?

    def return_after_celebrations_to(path)
      session[:return_to_after_celebrating] = path
    end

    def post_celebrating_path
      session.delete(:return_to_after_celebrating) || root_path
    end
end
