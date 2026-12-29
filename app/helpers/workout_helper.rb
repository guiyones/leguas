module WorkoutHelper
  def pace(km, duration_s)
    if seconds = seconds_per_km(km, duration_s)
      "#{seconds / 60}'#{(seconds % 60).to_s.rjust(2, "0")}\"/km"
    end
  end

  # "12:26 por km"
  def pace_per_km(km, duration_s)
    if seconds = seconds_per_km(km, duration_s)
      "#{duration_text(seconds)} por km"
    end
  end

  def speed(km, duration_s)
    if duration_s && duration_s > 0
      "#{(km.to_f * 3600 / duration_s).round(1).to_s.tr(".", ",")} km/h"
    end
  end

  def duration_text(duration_s)
    Walk.format_duration(duration_s)
  end

  # "58 min" ou "1h05"
  def short_duration(seconds)
    hours, minutes = (seconds / 60).divmod(60)
    hours.zero? ? "#{minutes} min" : format("%dh%02d", hours, minutes)
  end

  private
    def seconds_per_km(km, duration_s)
      if duration_s && km.to_f > 0
        (duration_s / km.to_f).round
      end
    end
end
