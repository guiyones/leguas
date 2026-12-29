# O desenho do perfil da rota, na conta do mockup semana.html: onde cada km, cada altitude e
# cada legenda caem num quadro de 1290 por 306. Só para mundos com peregrinação.
class User::Journey::Profile
  WIDTH = 1290
  HEIGHT = 306
  LEFT = 72
  RIGHT = 1252
  GROUND = 214
  HIGHEST_Y = 17.9
  LOWEST_Y = 184.17

  # A serra de trás: a média dos km em volta, mais baixa e mais mansa que a da frente.
  BACKDROP_STEP_KM = 6
  BACKDROP_SLOPE = 0.7
  BACKDROP_DROP = 18

  # As legendas, em 16 px: a linha de base e a metade da largura, com folga.
  SECTION_LABEL_Y = 22
  SECTION_LABEL_HALF = 98
  HERE_LABEL_HALF = 54
  HERE_LABEL_LIFT = 24
  # Em cima da seta: a altura acima da ponta dela e a folga até o morro.
  HERE_LABEL_ABOVE = 53
  HERE_LABEL_HILL_GAP = 6
  # Ao lado da seta: a distância dela, a altura da linha de base e a do pé das letras.
  HERE_LABEL_ASIDE = 20
  HERE_LABEL_ASIDE_ABOVE = 29
  HERE_LABEL_ASIDE_BOTTOM = 25
  # Quanto acima do morro mais alto a legenda do lado já passa livre por todos.
  HERE_LABEL_SKY_GAP = 7
  LABEL_HEIGHT = 18

  # Onde cai a legenda de cada parte, em fração da largura dela: longe dos morros mais altos.
  TRAINING_LABEL_AT = 0.62
  TRIP_LABEL_AT = 0.23

  Label = Data.define(:x, :y, :anchor)
  Section = Data.define(:trip, :starts_on, :last_day, :ends_at, :area, :label)
  Stretch = Data.define(:trip, :line, :area)
  Stop = Data.define(:name, :landmark, :x, :y, :passed)

  def initialize(journey)
    @journey = journey
    @world = journey.world
    @pilgrimage = @world.pilgrimage
    @position_km = journey.position_km
    @lowest, @highest = @pilgrimage.altitudes.map(&:last).minmax
  end

  def point_at(km) = [ x_at(km), y_at(@pilgrimage.altitude_at(km)) ]

  def here = point_at(@position_km)

  # O que foi andado em cada parte da rota, do começo dela. Quem parte para a viagem com o
  # treino incompleto deixa um vão entre as duas.
  def walked
    @world.regions.select { @journey.progress_km(it).positive? }.map do |region|
      walked_to = region.start_km + @journey.progress_km(region)
      Stretch.new(trip: region.trip?, line: line(region.start_km, walked_to), area: area(region.start_km, walked_to))
    end
  end

  def backdrop
    points = (0..@world.total_km.to_f).step(BACKDROP_STEP_KM).map { |km| [ x_at(km), y_at(average_altitude(km)) * BACKDROP_SLOPE + BACKDROP_DROP ] }
    close(path([ *points, [ RIGHT, points.last.last ] ]), LEFT, RIGHT)
  end

  # O treino e a viagem.
  def sections
    @sections ||= @world.regions.map do |region|
      Section.new(trip: region.trip?, starts_on: region.starts_on, last_day: region.trip_days.last, ends_at: region.landmarks.last&.name,
        area: area(region.start_km, region.end_km), label: section_label(region))
    end
  end

  # A partida, quando o mundo a nomeia, e as cidades.
  def stops
    first = @world.regions.first
    start = stop(first.start_name, nil, 0) if first.start_name

    [ start, *@world.landmarks.map { stop(it.name, it, it.world_km) } ].compact
  end

  # Em cima da seta, um pouco mais alto quando o morro ao lado pede. Se não couber ali, vai
  # para o lado mais baixo do morro; acima de todos eles, para a esquerda, longe do botão do topo.
  def here_label
    @here_label ||= begin
      x, y = here
      above = [ y - HERE_LABEL_ABOVE, highest_y_between(x - HERE_LABEL_HALF, x + HERE_LABEL_HALF) - HERE_LABEL_HILL_GAP ].min

      if above >= [ LABEL_HEIGHT, y - HERE_LABEL_ABOVE - HERE_LABEL_LIFT ].max
        Label.new(x: x, y: above, anchor: "middle")
      elsif above_all_hills?(y - HERE_LABEL_ASIDE_BOTTOM) || lower_on_the_left?(x)
        Label.new(x: x - HERE_LABEL_ASIDE, y: y - HERE_LABEL_ASIDE_ABOVE, anchor: "end")
      else
        Label.new(x: x + HERE_LABEL_ASIDE, y: y - HERE_LABEL_ASIDE_ABOVE, anchor: "start")
      end
    end
  end

  private
    def x_at(km) = LEFT + km.to_f * (RIGHT - LEFT) / @world.total_km.to_f
    def km_at(x) = (x - LEFT) * @world.total_km.to_f / (RIGHT - LEFT)

    # Um perfil todo plano fica no meio do quadro.
    def y_at(altitude)
      if @highest == @lowest
        (HIGHEST_Y + LOWEST_Y) / 2
      else
        HIGHEST_Y + (@highest - altitude) * (LOWEST_Y - HIGHEST_Y) / (@highest - @lowest)
      end
    end

    def stop(name, landmark, km)
      x, y = point_at(km)
      Stop.new(name: name, landmark: landmark, x: x, y: y, passed: landmark.nil? || @journey.landmark_reached?(landmark))
    end

    def line(from_km, to_km) = path(points_between(from_km, to_km))
    def area(from_km, to_km) = close(line(from_km, to_km), x_at(from_km), x_at(to_km))

    def points_between(from_km, to_km)
      inner = @pilgrimage.altitudes.map(&:first).select { it > from_km && it < to_km }
      [ from_km, *inner, to_km ].map { point_at(it) }
    end

    def path(points) = "M#{points.map { |x, y| "#{x.round(1)} #{y.round(1)}" }.join(" L")}"
    def close(line, left, right) = "#{line} L#{right.round(1)} #{GROUND} L#{left.round(1)} #{GROUND}Z"

    def average_altitude(km)
      around = @pilgrimage.altitudes.select { |point_km, _| (point_km - km).abs <= BACKDROP_STEP_KM }.map(&:last)
      around.any? ? around.sum / around.size.to_f : @pilgrimage.altitude_at(km)
    end

    def above_all_hills?(y) = y <= HIGHEST_Y - HERE_LABEL_SKY_GAP

    # O morro à esquerda da seta é mais baixo que o da direita, na largura da legenda.
    def lower_on_the_left?(x)
      highest_y_between(x - 2 * HERE_LABEL_HALF, x - HERE_LABEL_ASIDE) > highest_y_between(x + HERE_LABEL_ASIDE, x + 2 * HERE_LABEL_HALF)
    end

    # O ponto mais alto do morro entre dois x; fora da rota não há morro.
    def highest_y_between(left, right)
      from_km, to_km = [ left, right ].map { km_at(it).clamp(0, @world.total_km.to_f) }
      points_between(from_km, to_km).map(&:last).min
    end

    # Sai da frente de "Você está aqui" quando as duas cairiam na mesma linha.
    def section_label(region)
      left, right = x_at(region.start_km), x_at(region.end_km)
      x = left + (right - left) * (region.trip? ? TRIP_LABEL_AT : TRAINING_LABEL_AT)
      here_left, here_right = here_label_edges

      if (here_label.y - SECTION_LABEL_Y).abs < LABEL_HEIGHT && x + SECTION_LABEL_HALF > here_left && x - SECTION_LABEL_HALF < here_right
        x = x < here.first ? here_left - SECTION_LABEL_HALF : here_right + SECTION_LABEL_HALF
      end

      Label.new(x: x, y: SECTION_LABEL_Y, anchor: "middle")
    end

    def here_label_edges
      case here_label.anchor
      when "middle" then [ here_label.x - HERE_LABEL_HALF, here_label.x + HERE_LABEL_HALF ]
      when "end" then [ here_label.x - 2 * HERE_LABEL_HALF, here_label.x ]
      when "start" then [ here_label.x, here_label.x + 2 * HERE_LABEL_HALF ]
      end
    end
end
