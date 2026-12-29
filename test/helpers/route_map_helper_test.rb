require "test_helper"

class RouteMapHelperTest < ActionView::TestCase
  include ArtHelper

  setup { @user = users(:viajante) }

  test "com trace desenha a polilinha e rotula com o nome" do
    route = @user.routes.create!(name: "Volta do parque", km: 3, trace: [ [ 0, 0 ], [ 0.5, 1 ], [ 1, 0.2 ] ])
    svg = Nokogiri::HTML5.fragment(route_map(route)).at("svg")

    assert_equal "0 0 200 140", svg["viewBox"]
    assert_equal "img", svg["role"]
    assert_equal "Mapa da rota Volta do parque", svg["aria-label"]
    assert_equal 3, svg.at("polyline")["points"].split.size
  end

  test "sem trace usa a arte de reserva" do
    route = @user.routes.create!(name: "Volta", km: 3)
    img = Nokogiri::HTML5.fragment(route_map(route)).at("img[src*='art/routes/placeholder']")

    assert_equal "Rota Volta", img["alt"]
  end

  test "duas rotas na mesma página não repetem ids" do
    a = @user.routes.create!(name: "A", km: 3, trace: [ [ 0, 0 ], [ 1, 1 ] ])
    b = @user.routes.create!(name: "B", km: 3, trace: [ [ 0, 0 ], [ 1, 1 ] ])
    ids = Nokogiri::HTML5.fragment(route_map(a) + route_map(b)).css("[id]").map { |n| n["id"] }

    assert_equal ids.uniq, ids
    assert_not_empty ids
  end

  test "trace em linha reta mantém o filtro em coordenadas absolutas" do
    route = @user.routes.create!(name: "Reta", km: 3, trace: [ [ 0, 5 ], [ 10, 5 ] ])
    svg = Nokogiri::HTML5.fragment(route_map(route)).at("svg")

    assert_equal "userSpaceOnUse", svg.at("filter")["filterUnits"]
    assert_match "var(--color-notice)", svg.at("feFlood")["style"]
  end

  test "trace inválido gravado por fora cai na arte de reserva" do
    route = @user.routes.create!(name: "Volta", km: 3)
    route.update_column(:trace, { "x" => 1 })

    assert Nokogiri::HTML5.fragment(route_map(route)).at("img[src*='art/routes/placeholder']")
  end

  test "trace_map desenha um traçado qualquer com o rótulo dado" do
    svg = Nokogiri::HTML5.fragment(trace_map([ [ 0, 0 ], [ 1, 1 ] ], id: "walk-map-7", label: "Traçado")).at("svg")

    assert_equal "Traçado", svg["aria-label"]
    assert_equal 2, svg.at("polyline")["points"].split.size
    assert svg.at("#walk-map-7-bg")
  end

  test "trace_map devolve nil quando o traçado é inválido" do
    assert_nil trace_map(nil, id: "x", label: "y")
    assert_nil trace_map({ "x" => 1 }, id: "x", label: "y")
  end

  test "o traçado da caminhada ocupa o quadro sem deformar, com o começo marcado" do
    svg = Nokogiri::HTML5.fragment(walk_trace([ [ 0, 0 ], [ 100, 0 ], [ 100, 50 ] ])).at("svg")

    assert_equal "0 0 76 46", svg["viewBox"]
    assert_equal "5.0,6.5 71.0,6.5 71.0,39.5", svg.at("polyline")["points"]
    assert_equal [ "5.0", "6.5" ], %w[ cx cy ].map { svg.at("circle")[it] }
  end

  test "traçado alto cabe na altura, e o de um ponto só fica no meio" do
    assert_equal "38.0,5.0 38.0,41.0", trace_points([ [ 0, 0 ], [ 0, 9 ] ])
    assert_equal "38.0,23.0 38.0,23.0", trace_points([ [ 3, 3 ], [ 3, 3 ] ])
  end

  test "sem traçado válido a caminhada fica sem desenho" do
    assert_nil walk_trace(nil)
    assert_nil walk_trace({ "x" => 1 })
  end

  private
    def trace_points(trace) = Nokogiri::HTML5.fragment(walk_trace(trace)).at("polyline")["points"]
end
