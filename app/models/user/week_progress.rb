# What a week's challenges got from the walks and stair sessions of its days.
# The week is conquered as soon as all of them are done.
#
# Each walk plays one role, and only one that reaches the km asked can be the long walk or the
# next day's. The long walk is the longest of them, preferring those already followed by the
# next day's walk, so that a longer walk later doesn't undo a pair. All the others count as
# the week's walks. A role exists only in a week that asks for it.
class User::WeekProgress
  WALK_XP = 15
  LONG_WALK_XP = 30
  NEXT_DAY_WALK_XP = 30
  STAIRS_XP = 15
  COMPLETE_XP = 50

  def self.xp_per(challenge)
    case challenge.kind
    when :walks then WALK_XP
    when :long_walk then LONG_WALK_XP
    when :next_day_walk then NEXT_DAY_WALK_XP
    when :stairs then STAIRS_XP
    end
  end

  attr_reader :week, :suggestion

  def initialize(week, walks:, stair_sessions:, suggestion:)
    @week = week
    @walks = walks
    @stair_sessions = stair_sessions
    @suggestion = suggestion
  end

  # The km a challenge asks for, already held back by the suggestion.
  def target_km(challenge)
    case challenge.kind
    when :long_walk then suggestion.km
    when :next_day_walk then suggestion.next_day_km
    end
  end

  def done(challenge)
    case challenge.kind
    when :walks then [ timed_walks.size, challenge.count ].min
    when :long_walk then long_walk ? 1 : 0
    when :next_day_walk then next_day_walk ? 1 : 0
    when :stairs then [ @stair_sessions.size, challenge.count ].min
    end
  end

  def done?(challenge)
    done(challenge) >= (challenge.count || 1)
  end

  def conquered?
    week.challenges.any? && week.challenges.all? { done?(it) }
  end

  # The first day by which all of them were done.
  def conquered_on
    if conquered?
      (week.starts_on..week.ends_on).find { through(it).conquered? }
    end
  end

  def xp
    week.challenges.sum { done(it) * self.class.xp_per(it) } + (conquered? ? COMPLETE_XP : 0)
  end

  # The walk that plays the long walk's role, nil while none does.
  def long_walk
    @long_walk ||= longest(long_walk_candidates.select { next_day_walk_after(it) }.presence || long_walk_candidates)
  end

  # What the walk did for the week. The walks long enough count even beyond the number asked for.
  def role_of(walk)
    if walk == long_walk
      :long_walk
    elsif walk == next_day_walk
      :next_day_walk
    elsif timed_walks.include?(walk)
      :walks
    end
  end

  private
    # The same week as it stood at the end of that day.
    def through(date)
      self.class.new(week, walks: @walks.select { it.walked_on <= date },
        stair_sessions: @stair_sessions.select { it.climbed_on <= date }, suggestion: suggestion)
    end

    def next_day_walk
      @next_day_walk ||= next_day_walk_after(long_walk) if long_walk
    end

    def next_day_walk_after(walk)
      longest(next_day_candidates.select { it.walked_on == walk.walked_on + 1 })
    end

    def long_walk_candidates = @long_walk_candidates ||= walks_reaching(:long_walk)
    def next_day_candidates = @next_day_candidates ||= walks_reaching(:next_day_walk)

    # The other walks that last what the week asks for.
    def timed_walks
      @timed_walks ||= if challenge = challenge(:walks)
        (@walks - [ long_walk, next_day_walk ]).select { long_enough?(it, challenge) }
      else
        []
      end
    end

    # The first one, when tied.
    def longest(walks) = walks.max_by(&:km)

    def walks_reaching(kind)
      if challenge = challenge(kind)
        @walks.select { it.reaches?(target_km(challenge)) }
      else
        []
      end
    end

    def challenge(kind) = week.challenges.find { it.kind == kind }

    def long_enough?(walk, challenge)
      walk.duration_s.present? && walk.duration_s >= challenge.min_minutes * 60
    end
end
