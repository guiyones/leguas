require "test_helper"

class Strava::PolylineTest < ActiveSupport::TestCase
  def encode(points)
    last = [ 0, 0 ]
    points.map do |lat, lng|
      current = [ (lat * 1e5).round, (lng * 1e5).round ]
      deltas = current.zip(last).map { |a, b| a - b }
      last = current
      deltas.map { encode_value(it) }.join
    end.join
  end

  def encode_value(value)
    value = value < 0 ? ~(value << 1) : value << 1
    chars = +""
    while value >= 0x20
      chars << ((0x20 | (value & 0x1f)) + 63).chr
      value >>= 5
    end
    chars << (value + 63).chr
  end

  test "decodifica o exemplo do Google e normaliza" do
    trace = Strava::Polyline.trace("_p~iF~ps|U_ulLnnqC_mqNvxq`@")   # (38.5,-120.2) (40.7,-120.95) (43.252,-126.453)
    assert Route::Trace.valid?(trace)
    assert_equal 3, trace.size
    assert_operator trace.first.last, :>, trace.last.last          # norte em cima: o ponto mais ao sul tem y maior
  end

  test "polyline vazio não tem traçado" do
    assert_nil Strava::Polyline.trace("")
    assert_nil Strava::Polyline.trace(nil)
  end

  test "um ponto só não tem traçado" do
    assert_nil Strava::Polyline.trace(encode([ [ -22.9, -43.2 ] ]))
  end

  test "polyline longo cabe no limite de pontos" do
    points = 1000.times.map { |i| [ -22.9 + i * 0.0001, -43.2 + Math.sin(i / 10.0) * 0.001 ] }
    trace = Strava::Polyline.trace(encode(points))
    assert_operator trace.size, :<=, Route::Trace::MAX_POINTS
    assert Route::Trace.valid?(trace)
  end
end
