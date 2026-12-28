module DashboardsHelper
  # Em que dia da semana cada caminhada costuma cair, contando de segunda. É só sugestão.
  SUGGESTED_WEEKDAYS = { long_walk: 5, next_day_walk: 6 }.freeze

  Place = Data.define(:name, :region, :notes, :here, :reached, :goal)

  # "Faltam 117 dias", ou nada a partir do dia da largada.
  def days_to_departure(date)
    days = (date - Date.current).to_i
    "#{days == 1 ? "Falta" : "Faltam"} #{pluralize(days, "dia", plural: "dias")}" if days.positive?
  end

  # "seg 3/5"
  def short_day(date) = "#{l(date, format: "%a")} #{day_and_month(date)}"

  def challenge_state(week, challenge, progress)
    if progress.done?(challenge)
      "feito"
    elsif challenge.count
      "#{progress.done(challenge)} de #{challenge.count}"
    else
      suggested_day(week, challenge)
    end
  end

  # "sábado 9/1"
  def suggested_day(week, challenge)
    date = week.starts_on + SUGGESTED_WEEKDAYS.fetch(challenge.kind)
    "#{l(date, format: "%A")} #{day_and_month(date)}"
  end

  # Fora das semanas de treino, os dias são os da semana do calendário.
  def dashboard_days(week)
    first_day = week ? week.starts_on : Date.current.beginning_of_week
    (first_day..first_day + 6).to_a
  end

  # "5,2 km · 58 min", sem separar o número da unidade na quebra de linha.
  def walk_summary(walk)
    parts = [ format_km(walk.km), (short_duration(walk.duration_s) if walk.duration_s) ].compact
    safe_join parts.map { tag.span(it, class: "whitespace-nowrap") }, " · "
  end

  # "58 min" ou "1h05"
  def short_duration(seconds)
    hours, minutes = (seconds / 60).divmod(60)
    hours.zero? ? "#{minutes} min" : format("%dh%02d", hours, minutes)
  end

  # A lista do mapa: a partida, quando a região a nomeia, e os marcos.
  def map_places(journey)
    current = current_landmark(journey)

    journey.world.regions.flat_map do |region|
      landmarks = region.phases.flat_map(&:landmarks)
      [ starting_place(journey, region, here: current.nil?), *landmarks.map { landmark_place(journey, it, here: it == current, goal: it == landmarks.last) } ].compact
    end
  end

  def training_weeks(world) = world.phases.flat_map(&:weeks)

  def long_walk_km(week) = week.challenges.find { it.kind == :long_walk }&.km

  def bar_height(km, longest_km) = "height: #{(km * 100 / longest_km.to_f).round}%"

  # A coluna da semana por extenso, para quem não vê as cores.
  def week_column_text(week, current:, conquered:)
    km = long_walk_km(week)
    [
      "Semana #{week.region_number}",
      week_span(week),
      ("longa de #{format_km(km)}" if km),
      ("alívio" if week.light?),
      ("semana de chefe" if week.boss?),
      ("com carimbo" if conquered),
      ("você está aqui" if current)
    ].compact.join(", ")
  end

  # "3/5 a 7/5"
  def trip_span(region) = [ region.starts_on, region.phases.last.trip_day ].map { day_and_month(it) }.join(" a ")

  private
    # O último marco até a posição no mapa. Quem mudou de região está no começo da nova,
    # mesmo sem ter alcançado os marcos que pulou.
    def current_landmark(journey)
      journey.world.landmarks.reverse.find { it.world_km <= journey.position_km }
    end

    def starting_place(journey, region, here:)
      if region.start_name
        Place.new(name: region.start_name, region: region, notes: ("você está aqui" if here), here: here, reached: true, goal: false)
      end
    end

    def landmark_place(journey, landmark, here:, goal:)
      region = landmark.phase.region
      notes = [
        ("você está aqui" if here),
        ("próximo marco, faltam #{format_km(journey.km_to_next)}" if landmark == journey.next_milestone&.subject),
        ("chegada na semana #{region.weeks.size}, largada em #{day_and_month(region.next.starts_on)}" if goal && region.next&.trip?),
        ("#{short_day(landmark.phase.trip_day)}, #{format_km(landmark.phase.km)}" if region.trip?)
      ].compact.join(" · ")

      Place.new(name: landmark.name, region: region, notes: notes, here: here, reached: journey.landmark_reached?(landmark), goal: goal)
    end
end
