module CredentialsHelper
  # "km 30" ou, na viagem, "dom, 2/5"
  def credential_town_note(landmark)
    if day = landmark.phase.trip_day
      "#{l(day, format: "%a")}, #{day_and_month(day)}"
    else
      "km #{format_number(landmark.world_km)}"
    end
  end

  # "de 2 a 7 de maio de 2027" ou, numa viagem de um dia só, "em 2 de maio de 2027"
  def certificate_period(certificate)
    first, last = certificate.began_on, certificate.arrived_on
    first == last ? "em #{full_day(last)}" : "de #{long_span(first, last)} de #{last.year}"
  end
end
