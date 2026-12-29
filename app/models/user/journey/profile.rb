# O desenho do perfil da rota, na conta do mockup semana.html: onde cada km, cada altitude e
# cada legenda caem num quadro de 1290 por 306. Só para mundos com peregrinação.
class User::Journey::Profile
  WIDTH = 1290
  HEIGHT = 306

  # Onde a rota começa e acaba, o ponto mais alto e o mais baixo dela, e o chão.
  Frame = Data.define(:left, :right, :highest_y, :lowest_y, :ground)
  BAND = Frame.new(left: 72, right: 1252, highest_y: 17.9, lowest_y: 184.17, ground: 214)
  # No pé da festa, de ponta a ponta.
  CELEBRATION = Frame.new(left: 0, right: 1366, highest_y: 20, lowest_y: 130, ground: 200)

  # A serra de trás: a média dos km em volta, mais baixa e mais mansa que a da frente.
  BACKDROP_STEP_KM = 6
  BACKDROP_SLOPE = 0.7
  BACKDROP_DROP = 18

  # As legendas, em 16 px: a linha de base e a metade da largura, com folga.
  SECTION_LABEL_Y = 22
  SECTION_LABEL_HALF = 98
  HERE_LABEL_HALF = 54
  FINISHED_LABEL_HALF = 58
  HERE_LABEL_LIFT = 24
  # Em cima da seta: a altura acima da ponta dela e a folga até o morro.
  HERE_LABEL_ABOVE = 53
  HERE_LABEL_HILL_GAP = 6
  # O raio do anel da cidade escolhida, com a linha dele, e a folga da legenda até o centro.
  RING_RADIUS = 13
  HERE_LABEL_RING_GAP = 17
  # Ao lado da seta: a distância dela, a altura da linha de base e a do pé das letras.
  HERE_LABEL_ASIDE = 20
  HERE_LABEL_ASIDE_ABOVE = 29
  HERE_LABEL_ASIDE_BOTTOM = 25
  # A borda da página de 1366, vista do quadro: a legenda do lado direito não passa dela.
  PAGE_RIGHT = 1328
  # Quanto acima do morro mais alto a legenda do lado já passa livre por todos.
  HERE_LABEL_SKY_GAP = 7
  LABEL_HEIGHT = 18

  # Onde cai a legenda de cada parte, em fração da largura dela: longe dos morros mais altos.
  TRAINING_LABEL_AT = 0.62
  TRIP_LABEL_AT = 0.23

  Label = Data.define(:x, :y, :anchor)
  Section = Data.define(:region, :area, :label) do
    def trip = region.trip?
  end
  Stretch = Data.define(:trip, :line, :area)
  Stop = Data.define(:landmark, :x, :y, :passed) do
    def name = landmark.name
  end

  def initialize(journey, frame: BAND)
    @journey = journey
    @frame = frame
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
    close(path([ *points, [ @frame.right, points.last.last ] ]), @frame.left, @frame.right)
  end

  # O treino e a viagem.
  def sections
    @sections ||= @world.regions.map do |region|
      Section.new(region: region, area: area(region.start_km, region.end_km), label: section_label(region))
    end
  end

  # A partida, quando o mundo a nomeia, e as cidades.
  def stops = @world.places.map { stop(it) }

  def here_text = @world.finished? ? "Seus km até o fim" : "Você está aqui"

  # Em cima da seta, um pouco mais alto quando o morro ou o anel de uma cidade ao lado pede. Se não couber ali, vai
  # para o lado mais baixo do morro; acima de todos eles, para a esquerda, longe do botão do topo.
  def here_label
    @here_label ||= begin
      x, y = here
      left, right = x - here_label_half, x + here_label_half
      above = [ y - HERE_LABEL_ABOVE, highest_y_between(left, right) - HERE_LABEL_HILL_GAP, *ys_over_rings(left, right) ].min

      if above >= [ LABEL_HEIGHT, y - HERE_LABEL_ABOVE - HERE_LABEL_LIFT ].max
        Label.new(x: x, y: above, anchor: "middle")
      elsif above_all_hills?(y - HERE_LABEL_ASIDE_BOTTOM) || lower_on_the_left?(x)
        label_aside(x - HERE_LABEL_ASIDE, y, anchor: "end")
      else
        label_aside([ x + HERE_LABEL_ASIDE, PAGE_RIGHT - 2 * here_label_half ].min, y, anchor: "start")
      end
    end
  end

  private
    def here_label_half = @world.finished? ? FINISHED_LABEL_HALF : HERE_LABEL_HALF

    def x_at(km) = @frame.left + km.to_f * (@frame.right - @frame.left) / @world.total_km.to_f
    def km_at(x) = (x - @frame.left) * @world.total_km.to_f / (@frame.right - @frame.left)

    # Um perfil todo plano fica no meio do quadro.
    def y_at(altitude)
      if @highest == @lowest
        (@frame.highest_y + @frame.lowest_y) / 2
      else
        @frame.highest_y + (@highest - altitude) * (@frame.lowest_y - @frame.highest_y) / (@highest - @lowest)
      end
    end

    def stop(landmark)
      x, y = point_at(landmark.world_km)
      Stop.new(landmark: landmark, x: x, y: y, passed: @journey.landmark_reached?(landmark))
    end

    def line(from_km, to_km) = path(points_between(from_km, to_km))
    def area(from_km, to_km) = close(line(from_km, to_km), x_at(from_km), x_at(to_km))

    def points_between(from_km, to_km)
      inner = @pilgrimage.altitudes.map(&:first).select { it > from_km && it < to_km }
      [ from_km, *inner, to_km ].map { point_at(it) }
    end

    def path(points) = "M#{points.map { |x, y| "#{x.round(1)} #{y.round(1)}" }.join(" L")}"
    def close(line, left, right) = "#{line} L#{right.round(1)} #{@frame.ground} L#{left.round(1)} #{@frame.ground}Z"

    def average_altitude(km)
      around = @pilgrimage.altitudes.select { |point_km, _| (point_km - km).abs <= BACKDROP_STEP_KM }.map(&:last)
      around.any? ? around.sum / around.size.to_f : @pilgrimage.altitude_at(km)
    end

    def label_aside(x, y, anchor:)
      label = Label.new(x: x, y: y - HERE_LABEL_ASIDE_ABOVE, anchor: anchor)
      label.with(y: [ label.y, *ys_over_rings(*here_label_edges(label)) ].min)
    end

    # Onde a legenda passa livre pelo anel de cada cidade entre dois x. Qualquer uma pode ser a escolhida.
    def ys_over_rings(left, right)
      places = @world.places.map { point_at(it.world_km) }
      places.select { |x, _| x.between?(left - RING_RADIUS, right + RING_RADIUS) }.map { |_, y| y - HERE_LABEL_RING_GAP }
    end

    def above_all_hills?(y) = y <= @frame.highest_y - HERE_LABEL_SKY_GAP

    # O morro à esquerda da seta é mais baixo que o da direita, na largura da legenda.
    def lower_on_the_left?(x)
      highest_y_between(x - 2 * here_label_half, x - HERE_LABEL_ASIDE) > highest_y_between(x + HERE_LABEL_ASIDE, x + 2 * here_label_half)
    end

    # O ponto mais alto do morro entre dois x; fora da rota não há morro.
    def highest_y_between(left, right)
      from_km, to_km = [ left, right ].map { km_at(it).clamp(0, @world.total_km.to_f) }
      points_between(from_km, to_km).map(&:last).min
    end

    # Sai da frente da legenda da seta quando as duas cairiam na mesma linha.
    def section_label(region)
      left, right = x_at(region.start_km), x_at(region.end_km)
      x = left + (right - left) * (region.trip? ? TRIP_LABEL_AT : TRAINING_LABEL_AT)
      here_left, here_right = here_label_edges(here_label)

      if (here_label.y - SECTION_LABEL_Y).abs < LABEL_HEIGHT && x + SECTION_LABEL_HALF > here_left && x - SECTION_LABEL_HALF < here_right
        x = x < here.first ? here_left - SECTION_LABEL_HALF : here_right + SECTION_LABEL_HALF
      end

      Label.new(x: x, y: SECTION_LABEL_Y, anchor: "middle")
    end

    def here_label_edges(label)
      case label.anchor
      when "middle" then [ label.x - here_label_half, label.x + here_label_half ]
      when "end" then [ label.x - 2 * here_label_half, label.x ]
      when "start" then [ label.x, label.x + 2 * here_label_half ]
      end
    end
end
