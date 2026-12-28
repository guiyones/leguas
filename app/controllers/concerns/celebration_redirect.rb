# A comemoração pendente vem antes da página, e no fim delas a pessoa volta para back_to.
# Sem back_to, volta para a Fase.
module CelebrationRedirect
  extend ActiveSupport::Concern

  class_methods do
    def celebrate_first(**options)
      before_action :celebrate_before_page, **options
    end
  end

  private
    def celebrate_before_page
      if celebrating?
        return_after_celebrations_to request.path
        redirect_to celebration_path
      end
    end

    def celebrating? = Current.user.next_celebration_key.present?

    def return_after_celebrations_to(path)
      session[:return_to_after_celebrating] = path
    end

    def post_celebrating_path
      session.delete(:return_to_after_celebrating) || phase_path
    end
end
