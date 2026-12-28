module PlacesHelper
  Place = Data.define(:name, :region, :notes, :here, :reached, :goal, :story, :tips, :next_stop)
  RECOMMENDED = "Indicação de quem fez o caminho"

  # A lista do mapa: a partida, quando a região a nomeia, e os marcos.
  def map_places(journey)
    current = journey.current_landmark

    journey.world.regions.flat_map do |region|
      [ starting_place(journey, region, here: current.nil?), *region.landmarks.map { landmark_place(journey, it, here: it == current, goal: it == region.landmarks.last) } ].compact
    end
  end

  # O ponto de "1.663 m" não termina a frase: ela acaba no ponto seguido de espaço.
  def first_sentence(text) = text[/\A.+?[.!?](?=\s|\z)/m] || text

  private
    def starting_place(journey, region, here:)
      if region.start_name
        Place.new(name: region.start_name, region: region, notes: ("você está aqui" if here), here: here, reached: true, goal: false,
          story: region.start_story, tips: {}, next_stop: false)
      end
    end

    def landmark_place(journey, landmark, here:, goal:)
      region = landmark.phase.region
      next_stop = region == journey.current_region && landmark == journey.next_milestone&.subject
      notes = [
        ("você está aqui" if here),
        ("próximo marco, faltam #{format_km(journey.km_to_next)}" if next_stop),
        ("chegada na semana #{region.weeks.size}, largada em #{day_and_month(region.next.starts_on)}" if goal && region.next&.trip?),
        ("#{short_day(landmark.phase.trip_day)}, #{format_km(landmark.phase.km)}" if region.trip?)
      ].compact.join(" · ")

      Place.new(name: landmark.name, region: region, notes: notes, here: here, reached: journey.landmark_reached?(landmark), goal: goal,
        story: landmark.story, tips: landmark_tips(landmark), next_stop: next_stop)
    end

    def landmark_tips(landmark)
      {
        RECOMMENDED => landmark.recommended,
        (landmark.recommended ? "Outras opções para dormir" : "Onde dormir") => landmark.sleep,
        "Apoio no trecho" => landmark.support,
        "Altitude e relevo" => landmark.altitude
      }.compact_blank
    end
end
