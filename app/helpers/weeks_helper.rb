module WeeksHelper
  # "Semana 1 de 17 · 4/1 a 10/1", com o começo ou o alívio quando for o caso.
  def week_heading(week)
    [ week_title(week), week_details(week) ].join(" · ")
  end

  # "Semana 1 de 17"
  def week_title(week) = "Semana #{week.region_number} de #{week.phase.region.weeks.size}"

  # "4/1 a 10/1 · alívio"
  def week_details(week)
    [
      week_span(week),
      ("começa em #{day_and_month(week.starts_on)}" if week.starts_on.future?),
      ("alívio" if week.light?)
    ].compact.join(" · ")
  end

  # "7/1 a 13/1"
  def week_span(week)
    [ week.starts_on, week.ends_on ].map { day_and_month(it) }.join(" a ")
  end

  # Por que a longa ficou abaixo da do plano.
  def suggestion_line(suggestion)
    reason = suggestion.at_floor? ? "sugerida: #{format_km(suggestion.km)}, o começo do plano" : "sugerida pela sua mais longa do mês"
    "plano: #{format_km(suggestion.planned_km)}; #{reason}"
  end

  def day_and_month(date) = "#{date.day}/#{date.month}"
end
