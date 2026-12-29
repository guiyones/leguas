module ProgressRedirect
  extend ActiveSupport::Concern
  include CelebrationRedirect

  private
    def redirect_to_celebration_or(path, notice:)
      redirect_to celebration_or(path), notice: notice
    end

    # A lista em que o registro aparece: a do momento, a de uma peregrinação terminada ou a das outras.
    def walks_path_for(entry)
      world = World.on(entry.date)

      if world.nil?
        walks_path(others: 1)
      elsif world == World.current
        walks_path
      else
        walks_path(pilgrimage: world.key)
      end
    end
end
