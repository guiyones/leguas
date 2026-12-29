# Everything walked and climbed, newest first: the pilgrimage in weeks and the trip, and apart
# from it what no pilgrimage counts. The groups follow the journey's dates, so that their
# km always add up to its total. The totals are the pilgrimage's alone.
class User::WalkHistory
  # The week's stamp and the certificate belong to no single walk.
  FEAT_KINDS = %w[ phase landmark ].freeze

  # The week is nil on the trip.
  Group = Data.define(:region, :week, :km, :entries) do
    def trip? = region.trip?
  end

  attr_reader :journey

  def initialize(user, world:)
    @world = world
    @log = user.training_log
    @journey = User::Journey.new(user, world: world)
  end

  # A week without records has no group; one with stairs only has 0 km.
  def groups
    @groups ||= dates_by_period.map do |(region, week), dates|
      Group.new(region: region, week: week, km: dates.sum(BigDecimal(0)) { @log.km_on(it) }, entries: @log.entries_newest_first(dates))
    end.reverse
  end

  def others
    @others ||= @log.entries_newest_first(@log.dates.reject { World.on(it) })
  end

  def walks = @walks ||= journey.dates.flat_map { @log.walks_on(it) }
  def walked_s = walks.sum { it.duration_s.to_i }
  def climbed_m = walks.sum { it.elevation_gain_m.to_i } + journey.climbed_m
  def longest_km = walks.map(&:km).max

  def trip_km = @world.trip ? journey.walked_km(@world.trip) : 0
  def training_km = journey.total_km - trip_km
  def training_planned_km = @world.regions.reject(&:trip?).sum { it.planned_km || it.km }

  # Nil for a walk that did nothing for its week, or that belongs to none.
  def role_of(walk)
    if week = @world.week_on(walk.walked_on)
      journey.week_progress(week).role_of(walk)
    end
  end

  def feats_of(walk) = feats_by_walk.fetch(walk, [])

  private
    def dates_by_period = journey.dates.group_by { [ @world.region_on(it), @world.week_on(it) ] }

    def feats_by_walk
      @feats_by_walk ||= feats.group_by { walk_of(it) }
    end

    # A rehearsal goes to the first walk that met it alone. A town, reached by adding up the km,
    # and a rehearsal no single walk meets go to the last walk of the day.
    def walk_of(achievement)
      walks = @log.walks_on(journey.achieved_on(achievement))
      met = walks.find { achievement.subject.boss.met_by?(it) } if achievement.kind == "phase"
      met || walks.last
    end

    def feats
      achievements = journey.reached_milestones.filter_map { Achievement.find(it.key, world: @world) }.group_by(&:kind)
      FEAT_KINDS.flat_map { achievements.fetch(it, []) }
    end
end
