module CredentialsHelper
  # "km 30" ou, na viagem, "dom, 2/5"
  def credential_town_note(landmark)
    if day = landmark.phase.trip_day
      weekday_and_date(day)
    else
      "km #{format_number(landmark.world_km)}"
    end
  end

  # "na viagem, em 6 dias", os andados
  def trip_km_label(journey)
    days = journey.walked_dates(journey.world.trip).size
    [ "na viagem", ("em #{pluralize(days, "dia", plural: "dias")}" if days.positive?) ].compact.join(", ")
  end

  # "de 2 a 7 de maio de 2027" ou, numa viagem de um dia só, "em 2 de maio de 2027"
  def certificate_period(certificate)
    first, last = certificate.began_on, certificate.arrived_on
    first == last ? "em #{full_day(last)}" : "de #{full_span(first, last)}"
  end
end
