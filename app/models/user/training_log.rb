class User::TrainingLog
  attr_reader :walks, :stair_sessions

  def initialize(user)
    @walks = user.walks.order(:walked_on, :created_at, :id).to_a
    @stair_sessions = user.stair_sessions.reload.to_a
    @walks_by_date = walks.group_by(&:walked_on)
    @stair_sessions_by_date = stair_sessions.group_by(&:climbed_on)
  end

  def dates
    @dates ||= (@walks_by_date.keys | @stair_sessions_by_date.keys).sort
  end

  def walks_on(date) = @walks_by_date.fetch(date, [])
  def stair_sessions_on(date) = @stair_sessions_by_date.fetch(date, [])
  def km_on(date) = walks_on(date).sum(BigDecimal(0), &:km)

  def longest_km(range)
    walks.select { range.cover?(it.walked_on) }.map(&:km).max || BigDecimal(0)
  end

  def entries_newest_first(dates = self.dates)
    dates.flat_map { walks_on(it) + stair_sessions_on(it) }.sort_by { [ entry_date(it), it.created_at, it.id ] }.reverse
  end

  private
    def entry_date(entry)
      entry.is_a?(Walk) ? entry.walked_on : entry.climbed_on
    end
end
