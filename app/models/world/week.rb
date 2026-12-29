class World::Week
  SATURDAY = 5   # contando de segunda, que é 0

  attr_reader :number, :region_number, :phase, :challenges, :short_walks, :long_walk, :load, :stairs, :note

  def initialize(data, number:, region_number:, phase:)
    @short_walks, @long_walk, @load, @stairs, @note = data.values_at("short_walks", "long_walk", "load", "stairs", "note")
    @long_walk_weekday = parse_weekday(data.fetch("long_walk_weekday", SATURDAY), region_number)
    @light = data.fetch("light", false)
    @number = number
    @region_number = region_number
    @phase = phase
    @challenges = build_challenges(data["challenges"] || {})

    validate_challenges
  end

  def starts_on = phase.region.week_starts_on(region_number)

  # No domingo, ou antes, quando a região seguinte começa no meio da semana.
  def ends_on = [ starts_on + 6, phase.region.ends_on ].compact.min

  def covers?(date) = date.between?(starts_on, ends_on)

  # Em que dia a longa costuma cair. É só sugestão: ela vale em qualquer dia da semana.
  def long_walk_on = starts_on + @long_walk_weekday

  def long_walk_km = km_of(:long_walk)
  def next_day_walk_km = km_of(:next_day_walk)

  def light? = @light
  def boss? = phase.boss&.week == region_number

  private
    def km_of(kind) = challenges.find { it.kind == kind }&.km

    def parse_weekday(value, region_number)
      value.tap do
        unless [ *0..6 ].include?(value)
          raise World::Invalid, "semana #{region_number}: long_walk_weekday vai de 0 (segunda) a 6 (domingo), veio #{value}"
        end
      end
    end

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
