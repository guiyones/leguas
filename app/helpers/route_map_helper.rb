module RouteMapHelper
  MAP_WIDTH = 200
  MAP_HEIGHT = 140
  MAP_PADDING = 14

  # O quadro do traçado na lista de caminhadas, com a folga da bolinha do começo.
  WALK_TRACE = { width: 76, height: 46, padding: 5 }.freeze

  def route_map(route)
    trace_map(route.trace, id: "route-map-#{route.id}", label: "Mapa da rota #{route.name}") ||
      art_tag(:routes, :placeholder, label: "Rota #{route.name}")
  end

  # Desenha um traçado qualquer. Devolve nil quando ele não é válido.
  def trace_map(trace, id:, label:)
    return unless Route::Trace.valid?(trace)

    side = MAP_HEIGHT - 2 * MAP_PADDING
    left = (MAP_WIDTH - side) / 2.0
    coords = Route::Trace.normalize(trace).map { |x, y| [ (left + x * side).round(1), (MAP_PADDING + y * side).round(1) ] }

    tag.svg(viewBox: "0 0 #{MAP_WIDTH} #{MAP_HEIGHT}", role: "img", class: "route-map", "aria-label": label) do
      safe_join [ route_map_defs(id), route_map_body(id, coords) ]
    end
  end

  # Na lista de caminhadas, só a linha e onde ela começou. Quem usa diz por escrito aonde ela leva.
  def walk_trace(trace)
    if Route::Trace.valid?(trace)
      points = walk_trace_points(trace)

      tag.svg(class: "walk-trace", viewBox: "0 0 #{WALK_TRACE[:width]} #{WALK_TRACE[:height]}", "aria-hidden": true) do
        safe_join [ tag.polyline(points: points.map { it.join(",") }.join(" ")), tag.circle(cx: points.first[0], cy: points.first[1], r: 4) ]
      end
    end
  end

  private
    # O traçado inteiro no quadro, sem deformar e centralizado.
    def walk_trace_points(trace)
      spans = trace.transpose.map(&:minmax)
      sizes = WALK_TRACE.values_at(:width, :height)
      scale = spans.zip(sizes).filter_map { |(min, max), size| (size - 2 * WALK_TRACE[:padding]) / (max - min).to_f if max > min }.min || 0

      trace.map do |point|
        point.zip(spans, sizes).map { |value, (min, max), size| (size / 2.0 + (value - (min + max) / 2.0) * scale).round(1) }
      end
    end

    def route_map_defs(id)
      tag.defs do
        safe_join [
          tag.linearGradient(id: "#{id}-bg", x1: 0, y1: 0, x2: 0, y2: 1) do
            safe_join [ tag.stop(offset: 0, style: "stop-color: var(--color-deep)"),
                        tag.stop(offset: 1, style: "stop-color: var(--color-panel)") ]
          end,
          tag.filter(id: "#{id}-glow", filterUnits: "userSpaceOnUse", x: 0, y: 0, width: MAP_WIDTH, height: MAP_HEIGHT) do
            safe_join [ tag.feGaussianBlur(stdDeviation: 3, result: "blur"),
                        tag.feFlood(style: "flood-color: var(--color-glow)", "flood-opacity": 0.55, result: "tint"),
                        tag.feComposite(in: "tint", in2: "blur", operator: "in", result: "halo"),
                        tag.feMerge { safe_join [ tag.feMergeNode(in: "halo"), tag.feMergeNode(in: "SourceGraphic") ] } ]
          end
        ]
      end
    end

    def route_map_body(id, coords)
      start_x, start_y = coords.first
      safe_join [
        tag.rect(width: MAP_WIDTH, height: MAP_HEIGHT, fill: "url(##{id}-bg)"),
        tag.polyline(points: coords.map { |x, y| "#{x},#{y}" }.join(" "), fill: "none",
                     style: "stroke: var(--color-gold)", "stroke-width": 4,
                     "stroke-linejoin": "round", "stroke-linecap": "round", filter: "url(##{id}-glow)"),
        tag.circle(cx: start_x, cy: start_y, r: 5, style: "fill: var(--color-glow); stroke: var(--color-gold)",
                   "stroke-width": 2)
      ]
    end
end
