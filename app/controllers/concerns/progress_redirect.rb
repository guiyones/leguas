module ProgressRedirect
  extend ActiveSupport::Concern
  include CelebrationRedirect

  private
    def redirect_to_celebration_or(path, notice:)
      redirect_to celebration_or(path), notice: notice
    end
end
