module RouteProfileHelper
  # O perfil de altitude da rota, com um link para cada cidade. Nada num mundo sem peregrinação.
  def route_profile(journey, selected: nil)
    if journey.world.pilgrimage
      render "shared/profile", journey: journey, profile: User::Journey::Profile.new(journey), selected: selected
    end
  end

  # O mesmo perfil no pé da festa, só o desenho.
  def celebration_profile(journey)
    if journey.world.pilgrimage
      render "celebrations/profile", profile: User::Journey::Profile.new(journey, frame: User::Journey::Profile::CELEBRATION)
    end
  end

  # "O treino, até Consolação" ou "A viagem, de 2 a 7 de maio"
  def profile_section_name(section)
    if section.trip
      "A viagem, de #{long_span(*section.region.trip_days.minmax)}"
    else
      region_title(section.region)
    end
  end

  # "Você está no km 26,3" ou, terminada a peregrinação, "Seus km vão até o km 283"
  def profile_position_text(journey)
    "#{journey.world.finished? ? "Seus km vão até o" : "Você está no"} km #{format_number(journey.position_km)}"
  end

  # Em negrito, a cidade escolhida ou, sem escolha, a próxima parada e o fim de cada parte.
  def profile_stop_strong?(stop, journey, selected:)
    if selected
      stop.landmark == selected
    else
      stop.landmark == journey.next_stop || journey.world.regions.any? { it.landmarks.last == stop.landmark }
    end
  end
end
