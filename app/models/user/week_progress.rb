# What a week's challenges got from the walks and stair sessions of its days.
# The week is conquered as soon as all of them are done.
#
# Each walk plays one role: the longest is the long walk, the longest of the day right after
# it is the next day's, and only the others count as the week's walks. A role exists only in
# a week that asks for it.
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
    when :walks then [ other_walks.count { long_enough?(it, challenge) }, challenge.count ].min
    when :long_walk then reached?(long_walk, challenge) ? 1 : 0
    when :next_day_walk then long_walk_done? && reached?(next_day_walk, challenge) ? 1 : 0
    when :stairs then [ @stair_sessions.size, challenge.count ].min
    end
  end

  def done?(challenge)
    done(challenge) >= (challenge.count || 1)
  end

  def complete?
    week.challenges.any? && week.challenges.all? { done?(it) }
  end

  def conquered? = complete?

  def xp
    week.challenges.sum { done(it) * self.class.xp_per(it) } + (conquered? ? COMPLETE_XP : 0)
  end

  private
    def long_walk
      @long_walk ||= longest(@walks) if challenge(:long_walk)
    end

    def next_day_walk
      if long_walk && challenge(:next_day_walk)
        @next_day_walk ||= longest(@walks.select { it.walked_on == long_walk.walked_on + 1 })
      end
    end

    def other_walks = @walks - [ long_walk, next_day_walk ]

    # The first one, when tied.
    def longest(walks) = walks.max_by(&:km)

    def long_walk_done? = challenge(:long_walk).present? && done?(challenge(:long_walk))

    def challenge(kind) = week.challenges.find { it.kind == kind }

    def reached?(walk, challenge)
      walk.present? && walk.km >= target_km(challenge)
    end

    def long_enough?(walk, challenge)
      walk.duration_s.present? && walk.duration_s >= challenge.min_minutes * 60
    end
end
