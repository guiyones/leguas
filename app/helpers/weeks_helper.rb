module WeeksHelper
  # "Semana 1 de 17"
  def week_title(week) = "Semana #{week.region_number} de #{week.phase.region.weeks.size}"

  # "7/1 a 13/1"
  def week_span(week)
    [ week.starts_on, week.ends_on ].map { day_and_month(it) }.join(" a ")
  end
end
