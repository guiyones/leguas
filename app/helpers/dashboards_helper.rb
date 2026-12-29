module DashboardsHelper
  MISSING_ITEMS = { 1 => "Falta um item", 2 => "Faltam dois itens", 3 => "Faltam três itens", 4 => "Faltam quatro itens" }.freeze

  # "15 a 21 de fevereiro. Faltam três itens para o carimbo da semana."
  def week_summary(week, progress)
    missing = week.challenges.count { !progress.done?(it) }

    situation =
      if week.starts_on.future?
        "A semana começa em #{day_and_month(week.starts_on)}."
      elsif progress.conquered?
        "O carimbo da semana é seu."
      elsif missing.positive?
        "#{MISSING_ITEMS.fetch(missing)} para o carimbo da semana."
      end

    [ "#{long_span(week.starts_on, week.ends_on)}.", situation ].compact.join(" ")
  end

  # O anel em volta do número da semana: um arco por item, com 10 graus entre eles.
  def week_ring_arcs(count, center: 37, radius: 31)
    size = 360.0 / count

    Array.new(count) do |index|
      from, to = [ index * size + 5, (index + 1) * size - 5 ].map do |degrees|
        angle = degrees * Math::PI / 180
        "#{(center + radius * Math.sin(angle)).round(1)} #{(center - radius * Math.cos(angle)).round(1)}"
      end

      "M#{from}A#{radius} #{radius} 0 #{size > 190 ? 1 : 0} 1 #{to}"
    end
  end

  def week_item_name(challenge, progress)
    km = progress.target_km(challenge)
    challenge.kind == :long_walk ? "Caminhada longa de #{format_km(km)}" : challenge.label(km: km)
  end

  # Por que a longa ficou abaixo da do plano.
  def reduced_long_walk_line(suggestion)
    reason = suggestion.at_floor? ? "para #{format_km(suggestion.km)}, o começo do plano" : "pela sua mais longa do mês, de #{format_km(suggestion.longest_km)}"
    "O plano pede #{format_km(suggestion.planned_km)}. Reduzida #{reason}."
  end

  def challenge_state(week, challenge, progress)
    if progress.done?(challenge)
      "feito"
    elsif challenge.count
      "#{progress.done(challenge)} de #{challenge.count}"
    else
      suggested_day(week, challenge, progress)
    end
  end

  # "sábado, 9/1" ou "quinta, 11/2", ou "por fazer" quando não há mais um dia certo na semana para ela.
  def suggested_day(week, challenge, progress)
    date = suggested_date(week, challenge, progress)

    if date && week.covers?(date) && !date.past?
      "#{weekday(date)}, #{day_and_month(date)}"
    else
      "por fazer"
    end
  end

  # Os dias da viagem enquanto ela dura. Fora dela, de segunda a domingo: a semana de treino
  # ou, sem uma, a do calendário.
  def dashboard_days(region, week)
    if on_trip?(region)
      region.trip_days
    else
      first_day = week ? week.starts_on : Date.current.beginning_of_week
      (first_day..first_day + 6).to_a
    end
  end

  def dashboard_days_title(region, week)
    if on_trip?(region)
      "Os dias da viagem"
    elsif week&.starts_on&.future?
      "Os dias da semana #{week.region_number}"
    else
      "Os dias desta semana"
    end
  end

  # "Faltam 11,9 km", "A viagem começa em 2/5" quando o treino acabou antes dela, ou nada no fim da rota.
  def next_stop_line(journey)
    region = journey.next_stop.phase.region

    if region != journey.current_region
      "A viagem começa em #{day_and_month(region.starts_on)}"
    elsif journey.km_to_next
      km_left(journey.km_to_next)
    end
  end

  # "Faltam 11,9 km"
  def km_left(km) = "#{km < 2 ? "Falta" : "Faltam"} #{format_km(km)}"

  # O símbolo da semana por extenso, para quem não vê as cores.
  def week_column_text(week, symbol, current:)
    [
      "Semana #{week.region_number}",
      week_span(week),
      ("longa de #{format_km(week.long_walk_km)}" if week.long_walk_km),
      ("alívio" if week.light?),
      ("semana de ensaio" if week.boss?),
      ("com carimbo" if week_stamped?(symbol)),
      ("o ensaio espera" if symbol == :rehearsal_waiting),
      ("ensaio cumprido" if symbol.in?(%i[ rehearsal_done rehearsal_only ])),
      ("você está aqui" if current)
    ].compact.join(", ")
  end

  # "3/5 a 7/5"
  def trip_span(region) = region.trip_days.minmax.map { day_and_month(it) }.join(" a ")

  private
    def on_trip?(region) = region.trip_days.include?(Date.current)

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
