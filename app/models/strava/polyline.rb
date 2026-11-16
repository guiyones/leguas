# Transforma o polyline codificado do Strava (Google, precisão 5) no traçado
# normalizado de Route::Trace: norte em cima, proporção preservada.
module Strava::Polyline
  def self.trace(encoded)
    points = decode(encoded.to_s)
    return if points.size < 2

    mean_lat = points.sum(&:first) / points.size
    scale = Math.cos(mean_lat * Math::PI / 180)
    flat = points.map { |lat, lng| [ lng * scale, -lat ] }

    Route::Trace.normalize(simplify(flat, Route::Trace::MAX_POINTS))
  end

  def self.decode(encoded)
    points = []
    index = 0
    lat = lng = 0

    while index < encoded.length
      lat_delta, index = read_value(encoded, index)
      lng_delta, index = read_value(encoded, index)
      break if lng_delta.nil?

      lat += lat_delta
      lng += lng_delta
      points << [ lat / 1e5, lng / 1e5 ]
    end

    points
  end

  def self.read_value(encoded, index)
    result = shift = 0
    loop do
      char = encoded[index]
      return [ nil, index ] if char.nil?

      byte = char.ord - 63
      index += 1
      result |= (byte & 0x1f) << shift
      shift += 5
      break if byte < 0x20
    end
    [ (result & 1).zero? ? result >> 1 : ~(result >> 1), index ]
  end

  # Douglas-Peucker com tolerância crescente até caber em max pontos.
  def self.simplify(points, max)
    return points if points.size <= max

    tolerance = 1e-6
    loop do
      reduced = douglas_peucker(points, tolerance)
      return reduced if reduced.size <= max
      tolerance *= 1.5
    end
  end

  def self.douglas_peucker(points, tolerance)
    keep = Array.new(points.size, false)
    keep[0] = keep[-1] = true
    stack = [ [ 0, points.size - 1 ] ]

    until stack.empty?
      first, last = stack.pop
      far_index, far_distance = farthest(points, first, last)
      next unless far_distance > tolerance

      keep[far_index] = true
      stack << [ first, far_index ] << [ far_index, last ]
    end

    points.each_index.select { keep[it] }.map { points[it] }
  end

  def self.farthest(points, first, last)
    (first + 1...last).map { [ it, distance(points[it], points[first], points[last]) ] }.max_by(&:last) || [ first, 0 ]
  end

  def self.distance(point, from, to)
    dx, dy = to[0] - from[0], to[1] - from[1]
    length = Math.hypot(dx, dy)
    return Math.hypot(point[0] - from[0], point[1] - from[1]) if length.zero?

    ((point[0] - from[0]) * dy - (point[1] - from[1]) * dx).abs / length
  end

  private_class_method :decode, :read_value, :simplify, :douglas_peucker, :farthest, :distance
end
