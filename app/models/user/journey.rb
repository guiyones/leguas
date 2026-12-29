# Places the traveler by the calendar: the date says the region, the phase and the week,
# and the km walked in the region's dates move the traveler on its map.
# Nothing before the world starts counts.
class User::Journey
  LEAGUE_KM = 6
  XP_PER_KM = 10
  CLIMB_M_PER_XP = 5

  attr_reader :user, :world, :dates

  def initialize(user, world:)
    @user = user
    @world = world
    @log = user.training_log
    @dates = @log.dates.select { it >= world.starts_on }
    @progress_km = {}
    @boss_defeated_on = {}
    @week_progress = {}
  end

  def started? = Date.current >= world.starts_on
  def total_km = @total_km ||= km_on(dates)
  def climbed_m = dates.flat_map { @log.stair_sessions_on(it) }.sum(BigDecimal(0), &:climb_m)
  def leagues = (total_km / LEAGUE_KM).floor
  def accomplished_missions = user.missions.accomplished.where(date: world.starts_on..)

  def progress_km(region)
    @progress_km[region.key] ||= [ region.map_km(walked_km(region)), region.km ].min
  end

  # Real km, walked in the region's dates.
  def walked_km(region)
    km_on(dates_in(region))
  end

  # What the region gave: its km and the milestones reached in it.
  def region_xp(region)
    (walked_km(region) * XP_PER_KM).floor + region.milestones.select { reached?(it) }.sum(&:xp)
  end

  # When a region starts the traveler is at its beginning, having finished the one before or not.
  def position_km = current_region.start_km + progress_km(current_region)

  def current_region
    world.region_on(Date.current) || world.regions.first
  end

  def current_phase
    current_week&.phase || current_region.phases.find { !phase_completed?(it) } || current_region.phases.last
  end

  def current_week
    started? ? world.week_on(Date.current) : world.weeks.first
  end

  # The traveler leaves the map only at the end of the last region.
  def traveler_in?(phase)
    phase == current_phase && !finished?
  end

  # Walked means every town in it reached, not only left behind by the calendar.
  def stretch_state(phase)
    if traveler_in?(phase)
      :current
    elsif phase.landmarks.any? && phase.landmarks.all? { landmark_reached?(it) }
      :walked
    else
      :ahead
    end
  end

  def boss_appeared_on(phase)
    phase.boss.appears_on if phase.boss? && phase.boss.appears_on <= Date.current
  end

  def boss_defeated_on(phase)
    if appeared_on = boss_appeared_on(phase)
      @boss_defeated_on[phase.key] ||= dates.find do |date|
        date >= appeared_on && phase.boss.defeated_on?(date, log: @log, since: appeared_on)
      end
    end
  end

  def boss_status(phase)
    if phase_completed?(phase)
      :defeated
    elsif boss_appeared_on(phase)
      :waiting
    else
      :hidden
    end
  end

  # The boss asks for more than the current week's walks add up to.
  def boss_out_of_reach?(phase)
    suggested_km = long_walk_suggestion&.km_for(phase.boss) if boss_status(phase) == :waiting
    suggested_km.present? && !Walk.km_reach?(suggested_km, phase.boss.km)
  end

  # Phases before the current one whose boss still waits.
  def bosses_left_behind
    world.phases.take_while { it != current_phase }.select { boss_status(it) == :waiting }
  end

  # The current phase's boss and then the ones left behind. On the trip none is asked for:
  # the ones missing stay only in the row of weeks.
  def rehearsals
    current_region.trip? ? [] : [ current_phase, *bosses_left_behind ].select(&:boss?)
  end

  def phase_completed?(phase)
    phase.boss? ? boss_defeated_on(phase).present? : walked_to?(phase.end_km, phase.region)
  end

  def finished? = region_completed?(world.regions.last)

  def km_in_phase
    (position_km - current_phase.start_km).clamp(0, current_phase.km)
  end

  def next_milestone
    world.landmarks.find { it.world_km > position_km }&.milestone
  end

  # Where to walk to: with the whole route walked, the last town.
  def next_stop = next_milestone&.subject || world.landmarks.last

  # Real km still to walk, not km on the map.
  def km_to_next
    if milestone = next_milestone
      region = milestone.subject.phase.region
      region.real_km(milestone.at_km - [ position_km, region.start_km ].max)
    end
  end

  def reached_milestones
    @reached_milestones ||= world.milestones.select { reached?(it) }
  end

  # On arrival: a boss still waiting keeps only its insignia.
  def region_completed?(region) = walked_to?(region.end_km, region)

  def region_completed_on(region) = reached_on(region.end_km, region)

  # The days with a walk in them: climbing stairs moves nobody on the map.
  def walked_dates(region) = dates_in(region).select { @log.km_on(it).positive? }

  # Nil until the trip is walked to its end.
  def certificate
    Certificate.new(self) if world.trip && region_completed?(world.trip)
  end

  def reached_landmarks = world.landmarks.select { landmark_reached?(it) }

  def landmark_reached?(landmark)
    walked_to?(landmark.world_km, landmark.phase.region)
  end

  def landmark_reached_on(landmark) = reached_on(landmark.world_km, landmark.phase.region)

  def xp
    @xp ||= (total_km * XP_PER_KM).floor + reached_milestones.sum(&:xp) +
      Mission::XP * accomplished_missions.count + (climbed_m / CLIMB_M_PER_XP).floor +
      world.weeks.sum { week_progress(it).xp }
  end

  def week_progress(week)
    @week_progress[week] ||= begin
      week_dates = dates.select { week.covers?(it) }
      User::WeekProgress.new(week, walks: week_dates.flat_map { @log.walks_on(it) },
        stair_sessions: week_dates.flat_map { @log.stair_sessions_on(it) },
        suggestion: User::LongWalkSuggestion.new(week, log: @log))
    end
  end

  def week_conquered_on(week) = week_progress(week).conquered_on

  def long_walk_suggestion
    week_progress(current_week).suggestion if current_week
  end

  def completed_weeks
    world.weeks.select { week_progress(it).conquered? }
  end

  def level
    User::Level.new(xp)
  end

  def achievement_keys
    reached_milestones.map(&:key) + level.reached_titles.map { "title:#{it.key}" } +
      completed_weeks.map { "week:#{it.phase.key}:#{it.number}" }
  end

  # The day of the walk that brought the achievement.
  def achieved_on(achievement)
    subject = achievement.subject

    case achievement.kind
    when "region" then region_completed_on(subject)
    when "phase" then boss_defeated_on(subject)
    when "week" then week_conquered_on(subject)
    when "landmark" then landmark_reached_on(subject)
    end
  end

  private
    def dates_in(region) = dates.select { it.between?(region.starts_on, region.ends_on || it) }

    def km_on(dates) = dates.sum(BigDecimal(0)) { @log.km_on(it) }

    # By the km walked in the region itself: jumping to the next one reaches nothing.
    def walked_to?(world_km, region)
      world_km - region.start_km <= progress_km(region)
    end

    # The first day whose km, added to the ones before it in the region, get there.
    def reached_on(world_km, region)
      walked_km = 0

      dates_in(region).find do |date|
        walked_km += @log.km_on(date)
        world_km - region.start_km <= region.map_km(walked_km)
      end
    end

    def reached?(milestone)
      case milestone.kind
      when :landmark then landmark_reached?(milestone.subject)
      when :boss then boss_appeared_on(milestone.subject).present?
      when :phase then phase_completed?(milestone.subject)
      when :region then region_completed?(milestone.subject)
      end
    end
end
