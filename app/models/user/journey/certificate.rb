# O certificado da chegada: a viagem do primeiro dia andado até o dia em que ela se completou,
# com os km de verdade. O que se anda depois da chegada não entra.
class User::Journey::Certificate
  attr_reader :journey

  delegate :user, :world, to: :journey
  delegate :departure, :landmarks, to: :trip

  def initialize(journey)
    @journey = journey
  end

  def arrival = landmarks.last

  def began_on = trip_dates.first
  def arrived_on = trip_dates.last

  def trip_km = trip_dates.sum { user.training_log.km_on(it) }
  def trip_days = trip_dates.size

  def training_km = world.regions.reject(&:trip?).sum { journey.walked_km(it) }
  def training_weeks = world.weeks.size

  private
    def trip = world.trip

    def trip_dates
      @trip_dates ||= journey.walked_dates(trip).take_while { it <= journey.region_completed_on(trip) }
    end
end
