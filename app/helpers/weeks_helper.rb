module WeeksHelper
  # "7/1 a 13/1"
  def week_span(week)
    [ week.starts_on, week.ends_on ].map { "#{it.day}/#{it.month}" }.join(" a ")
  end
end
