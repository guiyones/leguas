# The long walk suggested for a week: the plan's, held back when the traveler's
# longest walk of the 30 days before it is too short to build on.
class User::LongWalkSuggestion
  CAP = BigDecimal("1.15")
  FLOOR_KM = 10
  WINDOW_DAYS = 30

  def initialize(week, log:)
    @week = week
    @log = log
  end

  def planned_km = km_of(:long_walk)

  def km
    [ planned_km, [ cap_km, FLOOR_KM ].max ].min if planned_km
  end

  # The longest walk of the 30 days before the week, the one that holds it back.
  def longest_km = @log.longest_km(window)

  def capped?
    planned_km.present? && km < planned_km
  end

  # Held back to the floor, not to the longest walk of the month.
  def at_floor?
    capped? && cap_km < FLOOR_KM
  end

  def next_day_km
    if planned_next_day_km = km_of(:next_day_walk)
      capped? ? round_to_half(planned_next_day_km * km / planned_km) : planned_next_day_km
    end
  end

  # What the week suggests toward a boss's feat. Nil when the week has no long walk or the
  # feat isn't measured by it.
  def km_for(boss)
    if km
      case boss.kind
      when "distance" then km
      when "consecutive_days" then km + (next_day_km || 0)
      end
    end
  end

  private
    def cap_km = round_to_half(longest_km * CAP)

    def window = (@week.starts_on - WINDOW_DAYS)..(@week.starts_on - 1)

    def km_of(kind)
      km = @week.challenges.find { it.kind == kind }&.km
      BigDecimal(km.to_s) if km
    end

    def round_to_half(km) = (km * 2).round / BigDecimal(2)
end
