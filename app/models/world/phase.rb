class World::Phase
  attr_reader :key, :name, :inspired_by, :symbol, :number, :region, :start_km, :km, :landmarks,
    :boss, :weeks, :focus, :insignia_name

  def initialize(data, region:, number:, start_km:, first_week:)
    @key, @name, @inspired_by, @symbol = data.values_at("key", "name", "inspired_by", "symbol")
    @km = BigDecimal(data.fetch("km").to_s)
    @region = region
    @number = number
    @start_km = start_km
    @landmarks = Array(data["landmarks"]).map { World::Landmark.new(it, phase: self) }.sort_by(&:at_km)

    @focus, @insignia_name = data.values_at("focus", "insignia_name")
    @boss = data["boss"] && World::Boss.new(data["boss"], phase: self)
    @weeks = build_weeks(Array(data["weeks"]), first_week: first_week)

    validate
  end

  def end_km = start_km + km
  def trip_day = (region.starts_on + number - 1 if region.trip?)
  def boss? = boss.present?

  def milestones
    landmarks.map(&:milestone) + [ World::Milestone.new(key: "phase:#{key}", kind: :phase, at_km: end_km, subject: self) ]
  end

  private
    def build_weeks(weeks_data, first_week:)
      weeks_data.map.with_index do |data, index|
        World::Week.new(data, number: index + 1, region_number: first_week + index, phase: self)
      end
    end

    def validate
      if landmarks.any? { !(it.at_km > 0 && it.at_km <= km) }
        raise World::Invalid, "fase #{key}: marco precisa ficar depois do km 0 e até o km #{km.to_s("F")}"
      end

      boss&.validate_week
    end
end
