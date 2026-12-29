# Everything walked and climbed, newest first: the pilgrimage in weeks and the trip, and apart
# from it what its journey doesn't count. The groups follow the journey's dates, so that their
# km always add up to its total.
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
    @others ||= @log.entries_newest_first(@log.dates - journey.dates)
  end

  # What was achieved on a day goes to its last walk.
  def feats_of(walk)
    if walk == @log.walks_on(walk.walked_on).last
      feats_by_date.fetch(walk.walked_on, [])
    else
      []
    end
  end

  private
    def dates_by_period = journey.dates.group_by { [ @world.region_on(it), @world.week_on(it) ] }

    def feats_by_date
      @feats_by_date ||= feats.group_by { journey.achieved_on(it) }
    end

    def feats
      achievements = journey.reached_milestones.filter_map { Achievement.find(it.key, world: @world) }.group_by(&:kind)
      FEAT_KINDS.flat_map { achievements.fetch(it, []) }
    end
end
