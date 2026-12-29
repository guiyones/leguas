class World::Region
  XP = 500

  attr_reader :world, :key, :name, :inspired_by, :trophy_name, :number, :start_name, :start_story,
    :phases, :start_km, :starts_on, :planned_km

  def initialize(data, world:, number:, start_km:)
    @world = world
    @key, @name, @inspired_by, @trophy_name = data.values_at("key", "name", "inspired_by", "trophy_name")
    @start_name, @start_story = data.values_at("start_name", "start_story")
    @number = number
    @start_km = start_km
    @starts_on = parse_date(data["starts_on"])
    @planned_km = parse_planned_km(data["planned_km"])
    @phases = build_phases(data.fetch("phases"))

    validate_weeks_start_on_monday
  end

  def end_km = phases.last.end_km
  def km = end_km - start_km

  # A cidade de onde se parte, quando a região a nomeia: fica no km 0 e não é um marco.
  def start
    @start ||= start_name && World::Landmark.new({ "key" => "start", "name" => start_name, "story" => start_story, "at_km" => 0 }, phase: phases.first)
  end

  def next = @world.regions[number]
  def previous = (@world.regions[number - 2] if number > 1)

  # De onde se sai a pé: a cidade que a região nomeia ou a última da anterior.
  def departure = start || previous&.landmarks&.last

  def weeks = phases.flat_map(&:weeks)
  def landmarks = phases.flat_map(&:landmarks)
  def week_starts_on(number) = starts_on + (number - 1).weeks

  # Sem semanas de treino, a região é uma viagem: cada fase é um dia.
  def trip? = weeks.none?
  def trip_days = phases.filter_map(&:trip_day)

  def ends_on = self.next&.starts_on&.yesterday

  # Multiplicam antes de dividir: a escala pode ser dízima, e os km planejados
  # precisam dar exatamente o fim do mapa.
  def map_km(real_km) = planned_km ? real_km * km / planned_km : real_km
  def real_km(map_km) = planned_km ? map_km * planned_km / km : map_km

  def milestones
    phases.flat_map(&:milestones) + [ World::Milestone.new(key: "region:#{key}", kind: :region, at_km: end_km, xp: XP, subject: self) ]
  end

  private
    def build_phases(phases_data)
      phase_start = start_km
      first_week = 1

      phases_data.map.with_index(1) do |data, number|
        World::Phase.new(data, region: self, number: number, start_km: phase_start, first_week: first_week).tap do |phase|
          phase_start = phase.end_km
          first_week += phase.weeks.size
        end
      end
    end

    def parse_planned_km(value)
      if value
        BigDecimal(value.to_s).tap do |km|
          raise World::Invalid, "região #{key}: planned_km precisa ser maior que zero, veio #{value}" unless km.positive?
        end
      end
    end

    def parse_date(value)
      Date.iso8601(value.to_s)
    rescue Date::Error
      raise World::Invalid, "região #{key}: starts_on precisa ser uma data, veio #{value.inspect}"
    end

    def validate_weeks_start_on_monday
      unless trip? || starts_on.monday?
        raise World::Invalid, "região #{key}: starts_on #{starts_on} não é segunda-feira"
      end
    end
end
