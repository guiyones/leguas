module TopbarHelper
  # As telas de cada item do menu, pelo controller que as mostra.
  TOPBAR_SECTIONS = {
    root_path: [ "Semana", %w[ dashboards ] ],
    map_path: [ "Caminho", %w[ maps ] ],
    credential_path: [ "Credencial", %w[ credentials certificates ] ],
    walks_path: [ "Caminhadas", %w[ walks stair_sessions routes profiles ] ]
  }.freeze

  def topbar_links
    safe_join TOPBAR_SECTIONS.map { |route, (name, controllers)| topbar_link(name, public_send(route), controllers) }
  end

  # "Faltam 116 dias para a largada", ou nada a partir do dia dela.
  def departure_countdown(date)
    days = (date - Date.current).to_i

    if days == 1
      safe_join [ "Falta ", tag.strong(days), " dia para a largada" ]
    elsif days > 1
      safe_join [ "Faltam ", tag.strong(days), " dias para a largada" ]
    end
  end

  def last_strava_sync(connection)
    "Última busca no Strava: #{connection.synced_at ? "há #{time_ago_in_words(connection.synced_at)}" : "ainda não buscou"}"
  end

  private
    # Só o endereço exato é a página atual; as outras telas do item marcam o grupo.
    def topbar_link(name, path, controllers)
      current =
        if current_page?(path, check_parameters: true)
          "page"
        elsif controllers.include?(controller_name)
          "true"
        end

      link_to name, path, aria: { current: current }
    end
end
