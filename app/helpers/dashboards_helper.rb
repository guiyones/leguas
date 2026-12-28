module DashboardsHelper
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
      suggested_day(week, challenge, progress)
    end
  end

  # "sábado 9/1" ou "quinta 11/2", ou "por fazer" quando não há mais um dia certo na semana para ela.
  def suggested_day(week, challenge, progress)
    date = suggested_date(week, challenge, progress)

    if date && week.covers?(date) && !date.past?
      "#{l(date, format: "%A").delete_suffix("-feira")} #{day_and_month(date)}"
    else
      "por fazer"
    end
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

  def bar_height(km, longest_km) = "height: #{(km * 100 / longest_km.to_f).round}%"

  # A coluna da semana por extenso, para quem não vê as cores.
  def week_column_text(week, current:, conquered:)
    [
      "Semana #{week.region_number}",
      week_span(week),
      ("longa de #{format_km(week.long_walk_km)}" if week.long_walk_km),
      ("alívio" if week.light?),
      ("semana de chefe" if week.boss?),
      ("com carimbo" if conquered),
      ("você está aqui" if current)
    ].compact.join(", ")
  end

  # "3/5 a 7/5"
  def trip_span(region) = [ region.starts_on, region.phases.last.trip_day ].map { day_and_month(it) }.join(" a ")

  private
    # O dia seguinte acompanha a longa: a feita ou, enquanto o dia dela não passa, a prevista.
    def suggested_date(week, challenge, progress)
      if challenge.kind == :long_walk
        week.long_walk_on
      elsif progress.long_walk
        progress.long_walk.walked_on + 1
      elsif !week.long_walk_on.past?
        week.long_walk_on + 1
      end
    end
end
