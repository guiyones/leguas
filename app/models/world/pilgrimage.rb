# A peregrinação para a qual se treina: nome, ano, fim e o perfil de altitude do mundo inteiro.
class World::Pilgrimage
  attr_reader :name, :year, :ends_on, :altitudes

  def initialize(data, world:)
    @world = world
    @name, @year = data.values_at("name", "year")
    @ends_on = parse_date(data["ends_on"])
    @altitudes = Array(data["altitudes"])

    validate_ends_on
    validate_altitudes
    validate_altitude_ends
  end

  def title = "#{name}, #{year}"

  # Proporcional entre os dois pontos vizinhos do perfil; fora dele, vale a ponta.
  def altitude_at(km)
    km = km.to_f.clamp(altitudes.first.first, altitudes.last.first)
    after = altitudes.bsearch_index { |point_km, _| point_km >= km }
    to_km, to_altitude = altitudes[after]

    if to_km == km
      to_altitude.to_f
    else
      from_km, from_altitude = altitudes[after - 1]
      from_altitude + (to_altitude - from_altitude) * (km - from_km) / (to_km - from_km)
    end
  end

  private
    def parse_date(value)
      Date.iso8601(value.to_s)
    rescue Date::Error
      raise World::Invalid, "peregrinação: ends_on precisa ser uma data, veio #{value.inspect}"
    end

    def validate_ends_on
      last_start = @world.regions.last.starts_on

      if ends_on < last_start
        raise World::Invalid, "peregrinação: ends_on #{ends_on} é antes do começo da última região, em #{last_start}"
      end
    end

    def validate_altitudes
      unless altitudes.all? { point?(it) } && altitudes.each_cons(2).all? { |(earlier, _), (later, _)| earlier < later }
        raise World::Invalid, "peregrinação: o perfil de altitude precisa ser uma lista de pares [km, altitude] em km crescente"
      end
    end

    def point?(point) = point.is_a?(Array) && point.size == 2 && point.all?(Numeric)

    def validate_altitude_ends
      ends = [ altitudes.first, altitudes.last ].map { |km, _| km && BigDecimal(km.to_s) }

      unless ends == [ 0, @world.total_km ]
        raise World::Invalid, "peregrinação: o perfil de altitude precisa ir do km 0 ao km #{@world.total_km.to_s("F")}"
      end
    end
end
