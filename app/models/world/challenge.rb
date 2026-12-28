class World::Challenge < Data.define(:kind, :count, :min_minutes, :km, :load_kg)
  KINDS = %i[ long_walk next_day_walk walks stairs ].freeze

  def self.from(kind, data)
    new(kind: kind.to_sym, count: data["count"], min_minutes: data["min_minutes"], km: data["km"], load_kg: data["load_kg"])
  end

  def label
    case kind
    when :walks then "#{count} caminhadas de #{min_minutes} min"
    when :long_walk then [ "Longão de #{formatted_km} km", ("com #{load_kg} kg" if load_kg) ].compact.join(" ")
    when :next_day_walk then "No dia seguinte, #{formatted_km} km"
    when :stairs then "#{count} #{count == 1 ? "sessão" : "sessões"} de escada"
    end
  end

  def max_xp = User::WeekProgress.xp_per(self) * (count || 1)

  private
    def formatted_km
      ActiveSupport::NumberHelper.number_to_rounded(km, precision: 1, strip_insignificant_zeros: true)
    end
end
