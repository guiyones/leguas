class World::Week
  attr_reader :number, :region_number, :phase, :challenges, :short_walks, :long_walk, :load, :stairs, :note

  def initialize(data, number:, region_number:, phase:)
    @short_walks, @long_walk, @load, @stairs, @note = data.values_at("short_walks", "long_walk", "load", "stairs", "note")
    @light = data.fetch("light", false)
    @number = number
    @region_number = region_number
    @phase = phase
    @challenges = build_challenges(data["challenges"] || {})

    validate_challenges
  end

  def starts_on = phase.region.week_starts_on(region_number)
  def ends_on = starts_on + 6
  def covers?(date) = date.between?(starts_on, ends_on)

  def long_walk_km = challenges.find { it.kind == :long_walk }&.km

  def light? = @light
  def boss? = phase.boss&.week == region_number
  def stairs? = stairs.present? && stairs != "não"

  private
    def build_challenges(data)
      unknown = data.keys - World::Challenge::KINDS.map(&:to_s)
      raise World::Invalid, "semana #{region_number}: desafio desconhecido #{unknown.join(", ")}" if unknown.any?

      World::Challenge::KINDS.filter_map { |kind| World::Challenge.from(kind, data[kind.to_s]) if data[kind.to_s] }
    end

    def validate_challenges
      without_km = challenges.select { it.needs_km? && it.km.blank? }.map(&:kind)
      raise World::Invalid, "semana #{region_number}: falta km em #{without_km.join(", ")}" if without_km.any?

      if challenges.any? { it.kind == :next_day_walk } && challenges.none? { it.kind == :long_walk }
        raise World::Invalid, "semana #{region_number}: next_day_walk precisa de long_walk na mesma semana"
      end
    end
end
