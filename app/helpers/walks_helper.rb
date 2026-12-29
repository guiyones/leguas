module WalksHelper
  # "Longa da semana", "No dia seguinte" ou "Caminhada de 45 min"
  def walk_role_text(role, week)
    case role
    when :long_walk then "Longa da semana"
    when :next_day_walk then "No dia seguinte"
    when :walks then "Caminhada de #{week.challenges.find { it.kind == :walks }.min_minutes} min"
    end
  end

  # Ensaio em vinho, cidade em verde.
  def walk_feat_tag(achievement)
    subject = achievement.subject

    case achievement.kind
    when "phase" then tag.strong(subject.boss.name, class: "walk__rehearsal")
    when "landmark" then tag.strong("Carimbo #{subject.of_name}", class: "walk__stamp")
    end
  end

  # "sáb, 6/2" ou, com o ano, "dom, 20/12/2026"
  def entry_day(entry, year: false)
    [ weekday_and_date(entry.date), (entry.date.year if year) ].compact.join("/")
  end

  # "a caminhada de 14 km de sáb, 6/2", para os links que se repetem em cada linha.
  def entry_name(entry)
    day = entry_day(entry)
    entry.is_a?(Walk) ? "a caminhada de #{format_km(entry.km)} de #{day}" : "a escada de #{day}"
  end

  # "4.507 passos · Com chuva"
  def entry_notes(entry)
    steps = "#{number_with_delimiter(entry.steps)} passos" if entry.is_a?(Walk) && entry.steps
    [ steps, entry.note.presence ].compact.join(" · ")
  end

  # "Antes de 4 de janeiro" ou, havendo também de depois da peregrinação, "Fora da peregrinação"
  def other_walks_label(entries, world)
    if entries.all? { it.date < world.starts_on }
      "Antes de #{long_day(world.starts_on)}"
    else
      "Fora da peregrinação"
    end
  end

  def no_walks_text(world)
    if Date.current < world.starts_on
      "As caminhadas começam a contar em #{long_day(world.starts_on)}."
    elsif world.finished?
      "Nenhuma caminhada nesta peregrinação."
    else
      "Nenhuma caminhada ainda."
    end
  end

  # "de 520 km de treino" ou, com km na viagem, uma linha para cada parte.
  def pilgrimage_km_lines(history)
    planned = "de #{format_km(history.training_planned_km)} de treino"

    if history.trip_km.positive?
      [ "#{format_number(history.training_km)} #{planned}",
        "#{format_number(history.trip_km)} de #{format_km(history.journey.world.trip.km)} de viagem" ]
    else
      [ planned ]
    end
  end

  # "Última busca hoje, às 11h40."
  def strava_search_line(time)
    if time
      day = { Date.current => "hoje", Date.yesterday => "ontem" }.fetch(time.to_date) { "em #{day_and_month(it)}" }
      "Última busca #{day}, às #{l(time, format: "%-Hh%M")}."
    else
      "Nenhuma busca ainda."
    end
  end
end
