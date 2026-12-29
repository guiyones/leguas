module StampsHelper
  # Como nos desenhos aprovados, pela posição da cidade na rota: três cores que se alternam, cada carimbo um pouco torto.
  STAMP_COLORS = %w[ wine forest stamp ].freeze
  STAMP_TILTS = [ -9, 6, -4, 3, -6, 9, -3, 5, -7, 4, -5, 8, -4, 6, -8, 3 ].freeze

  # A partir daqui o nome só cabe na curva com a letra menor.
  LONG_STAMP_NAME = 14

  def stamp_color(landmark) = STAMP_COLORS[stamp_position(landmark) % STAMP_COLORS.size]
  def stamp_tilt(landmark) = STAMP_TILTS[stamp_position(landmark) % STAMP_TILTS.size]
  def long_stamp_name?(landmark) = landmark.name.length >= LONG_STAMP_NAME

  # "6 fev 2027"
  def stamp_date(date) = l(date, format: "%-d %b %Y")

  private
    def stamp_position(landmark) = landmark.phase.region.world.landmarks.index(landmark)
end
