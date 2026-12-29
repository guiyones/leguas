module ProgressRedirect
  extend ActiveSupport::Concern
  include CelebrationRedirect

  private
    def redirect_to_celebration_or(path, notice:)
      redirect_to celebration_or(path), notice: notice
    end

    # A lista em que o registro aparece. Antes de excluir: depois a jornada já não tem a data dele.
    def walks_path_for(entry)
      walks_path(others: (1 unless Current.user.journey.dates.include?(entry.date)))
    end
end
