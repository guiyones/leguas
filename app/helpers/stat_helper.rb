module StatHelper
  def stat(value, unit:)
    tag.p class: "stat" do
      safe_join [ tag.span(format_number(value), class: "stat__value"), tag.span(unit, class: "stat__unit") ], " "
    end
  end

  # "14,5 km"
  def format_km(km) = "#{format_number(km)} km"

  # "14,5"
  def format_number(number)
    number_with_precision number, precision: 1, strip_insignificant_zeros: true
  end
end
