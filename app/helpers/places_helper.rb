module PlacesHelper
  Stretch = Data.define(:name, :period, :focus, :state, :landmarks, :rehearsal, :trip)

  # "Segunda, 3 de maio, 24 km", "km 46 no mapa" ou "A partida"
  def place_when(journey, place)
    if place == journey.world.start
      "A partida"
    elsif place.phase.region.trip?
      "#{weekday_and_day(place.phase.trip_day).upcase_first}, #{format_km(place.phase.km)}"
    else
      "km #{format_number(place.world_km)} no mapa"
    end
  end

  # Só na cidade para onde ele anda ou, no fim da rota, na última.
  def place_situation(journey, place)
    if place == journey.world.landmarks.last && journey.landmark_reached?(place)
      "Você chegou."
    elsif place == journey.next_stop
      "Próxima parada. #{next_stop_line(journey)}."
    end
  end

  # "Faltam 11,9 km", "A viagem começa em 2/5" quando o treino acabou antes dela, ou nada no fim da rota.
  def next_stop_line(journey)
    region = journey.next_stop.phase.region

    if region != journey.current_region
      "A viagem começa em #{day_and_month(region.starts_on)}"
    elsif journey.km_to_next
      km_left(journey.km_to_next)
    end
  end

  # "Faltam 11,9 km". Enquanto a cidade não chega, falta pelo menos 0,1.
  def km_left(km) = "#{km < 2 ? "Falta" : "Faltam"} #{format_km([ km, BigDecimal("0.1") ].max)}"

  # As dicas da cidade, com o título de cada uma. As que faltam ficam de fora.
  def place_tips(place)
    {
      "Onde dormir" => place_beds(place),
      "Apoio no trecho" => [ place.support ].compact_blank,
      "Relevo do dia" => [ place.altitude ].compact_blank
    }.compact_blank
  end

  # "O treino, até Consolação" ou "A viagem, até Aparecida"
  def region_title(region)
    [ region.trip? ? "A viagem" : "O treino", ("até #{region.landmarks.last.name}" if region.landmarks.any?) ].compact.join(", ")
  end

  # Os trechos do treino, um por um, e a viagem, inteira num só.
  def stretches(journey)
    journey.world.regions.flat_map do |region|
      region.trip? ? [ trip_stretch(journey, region) ] : region.phases.map { training_stretch(journey, it) }
    end
  end

  # "carimbada", "km 46" ou "seg 3/5, 24 km"
  def town_note(journey, landmark)
    if journey.landmark_reached?(landmark)
      "carimbada"
    elsif landmark.phase.region.trip?
      "#{short_day(landmark.phase.trip_day)}, #{format_km(landmark.phase.km)}"
    else
      "km #{format_number(landmark.world_km)}"
    end
  end

  private
    # A indicada por quem fez o caminho vem primeiro. Sem ela, as outras dispensam o rótulo.
    def place_beds(place)
      if place.recommended.present?
        beds = { "A indicada:" => place.recommended, "Outras opções:" => place.sleep }.compact_blank
        beds.map { |label, text| safe_join([ tag.strong(label), text ], " ") }
      else
        [ place.sleep ].compact_blank
      end
    end

    def training_stretch(journey, phase)
      state = journey.stretch_state(phase)

      Stretch.new(name: phase.name, period: stretch_period(stretch_weeks(phase), (current_week_name(journey) if state == :current)), focus: phase.focus,
        state: state, landmarks: phase.landmarks, rehearsal: (phase if phase.boss?), trip: false)
    end

    def trip_stretch(journey, region)
      here = region == journey.current_region && journey.under_way?

      Stretch.new(name: region_title(region),
        period: stretch_period("De #{long_span(*region.trip_days.minmax)}, #{format_km(region.km)} a pé", (current_trip_day_name(region) if here)),
        focus: ("Cada km caminhado é um km no mapa" unless region.planned_km),
        state: here ? :current : :trip, landmarks: region.landmarks, rehearsal: nil, trip: true)
    end

    # "Semanas 5 a 8"
    def stretch_weeks(phase)
      first, last = phase.weeks.map(&:region_number).minmax

      if first
        first == last ? "Semana #{first}" : "Semanas #{first} a #{last}"
      end
    end

    # "Semanas 5 a 8, semana 6 agora"
    def stretch_period(period, current)
      [ period, ("#{current} agora" if current) ].compact.join(", ")
    end

    # Antes do começo a semana 1 só espera: não há uma em curso.
    def current_week_name(journey)
      "semana #{journey.current_week.region_number}" if journey.started? && journey.current_week
    end

    def current_trip_day_name(region)
      if index = region.trip_days.index(Date.current)
        "dia #{index + 1}"
      end
    end
end
