module ProgressRedirect
  extend ActiveSupport::Concern
  include CelebrationRedirect

  private
    def redirect_to_celebration_or(path, notice:, back_to: nil)
      redirect_to celebration_or(path, back_to: back_to), notice: notice
    end
end
