require "test_helper"

# As telas com o conteúdo de verdade, nas datas que importam: antes do começo, no
# treino, na viagem e depois dela.
class RealWorldScreensTest < ActionDispatch::IntegrationTest
  DATES = [ "2026-12-28", "2027-01-20", "2027-05-01", "2027-05-02", "2027-05-05", "2027-06-01" ].freeze
  SCREENS = %i[ dashboard phase map journal trophies menu walks ].freeze

  setup { @user = users(:viajante) }

  DATES.each do |date|
    test "as telas abrem em #{date} para quem acabou de chegar" do
      open_all_screens on: date
    end

    test "as telas abrem em #{date} para quem vem do Vento Austral" do
      walk_on @user, 12, on: Date.new(2026, 12, 20)
      walk_on @user, 8, on: Date.new(2026, 11, 2)
      @user.celebrations.create!(key: "phase:primeiros_passos")

      open_all_screens on: date

      assert_select ".history-list li", 2
      assert @user.celebrations.exists?(key: "phase:primeiros_passos")
    end
  end

  test "as telas abrem com o mundo inteiro vencido" do
    travel_whole_world @user

    open_all_screens on: Date.current.iso8601

    get trophies_url
    assert_select "[data-testid=certificate]", 2
    assert_select "[data-insignia]", 10
  end

  test "toda comemoração do mundo abre" do
    travel_to Date.new(2027, 5, 2).noon           # os quatro chefes esperando
    sign_in @user
    assert_equal %w[ boss ], open_all_celebrations

    travel_whole_world @user
    2.times { walk_on @user, 5, on: Date.new(2027, 1, 6), minutes: 50 }   # fecham a semana 1
    assert_equal %w[ landmark phase region title week ], open_all_celebrations
  end

  test "o Caminho abre na próxima parada, com a história dela inteira" do
    open_on Date.new(2027, 1, 6), map_url

    assert_select ".place h1", text: "Andradas"
    assert_select ".place", text: /km 30 no mapa\s+Andradas\s+Próxima parada\. Faltam 96,9 km\.\s+Andradas já é Minas Gerais\..*decolam parapentes\./m
    assert_select ".place section", 0
    assert_select "[data-testid=profile] a", 17
    assert_equal World.current.landmarks.map { map_path(place: it.key) }, css_select(".stretch li a").map { it["href"] }
  end

  test "o Caminho em Luminosa conta onde dormir, com a indicada primeiro, o apoio e o relevo" do
    open_on Date.new(2027, 1, 6), map_url(place: "luminosa")

    assert_select ".place", text: /Segunda, 3 de maio, 24 km\s+Luminosa\s+Distrito de Brazópolis/
    assert_equal [ "Onde dormir", "Apoio no trecho", "Relevo do dia" ], css_select(".place section h2").map(&:text)
    assert_select ".place section:first-of-type p:first-of-type", text: /\AA indicada: Pousada Panorâmica/
    assert_select ".place section:first-of-type p:last-of-type", text: /\AOutras opções: Casa da Família/
    assert_select ".place section", text: /Dona Garapa/
    assert_select ".place section", text: /659 m de subida/
  end

  test "o Caminho em Barra conta só a história, em Consolação também onde dormir, e na partida a dela" do
    open_on Date.new(2027, 1, 6), map_url(place: "barra")
    assert_select ".place", text: /km 52 no mapa\s+Barra\s+Do alto da serra/
    assert_select ".place section", 0

    get map_url(place: "consolacao")
    assert_equal [ "Onde dormir" ], css_select(".place section h2").map(&:text)
    assert_select ".place section p", text: /\ANoite de sábado/

    get map_url(place: "start")
    assert_select ".place", text: /A partida\s+Águas da Prata\s+Em 1876.*inaugurado aqui, em 2003/m
    assert_select ".place section", 0
  end

  test "o Caminho mostra os quatro trechos do treino e os seis dias da viagem" do
    walk_on @user, 97, on: Date.new(2027, 1, 23)
    open_on Date.new(2027, 2, 10), map_url

    assert_equal [ "Até Andradas", "Até Ouro Fino", "Até Tocos do Moji", "Até Consolação", "A viagem, até Aparecida" ], css_select(".stretch h2").map(&:text)
    assert_equal %w[ walked current ahead ahead trip ], css_select(".stretch").map { it["data-state"] }
    assert_equal [ "Semanas 1 a 4", "Semanas 5 a 8, você está aqui", "Semanas 9 a 12", "Semanas 13 a 17", "De 2 a 7 de maio, 127 km a pé" ],
      css_select(".stretch__period").map { it.text.strip }
    assert_select ".stretch", text: /Descidas e os primeiros dias seguidos/
    assert_select ".stretch li", text: /Andradas\s+carimbada/
    assert_select ".stretch li", text: /Consolação\s+km 161/
    assert_equal [ "Paraisópolis dom 2/5, 21 km", "Luminosa seg 3/5, 24 km", "Campista ter 4/5, 20 km",
      "Campos do Jordão qua 5/5, 14 km", "Pedrinhas qui 6/5, 28 km", "Aparecida sex 7/5, 20 km" ], css_select(".stretch[data-state=trip] li").map { it.text.squish }
    assert_equal [ "Ensaio da semana 3 12 km numa caminhada. Cumprido em 23/1.", "Ensaio da semana 7 16 km numa caminhada, a partir de 15/2.",
      "Ensaio da semana 11 21 km numa caminhada, a partir de 15/3.", "Ensaio da semana 15 28 km numa caminhada, a partir de 12/4." ],
      css_select(".stretch__rehearsal div").map { it.text.squish }
  end

  test "com a rota inteira andada o Caminho abre em Aparecida" do
    travel_whole_world @user
    open_on Date.current, map_url

    assert_select ".place h1", text: "Aparecida"
    assert_select ".stretch li[data-reached=true]", 16
  end

  test "na viagem o Caminho não pede ensaio que faltou nem carimba a cidade pulada" do
    walk_on @user, 21, on: Date.new(2027, 5, 2)
    walk_on @user, 24, on: Date.new(2027, 5, 3)
    open_on Date.new(2027, 5, 4), map_url

    assert_select ".place", text: /Terça, 4 de maio, 20 km\s+Campista\s+Próxima parada\. Faltam 20 km\./
    assert_equal [ "Paraisópolis carimbada", "Luminosa carimbada" ], css_select(".stretch li[data-reached=true]").map { it.text.squish }
    assert_equal [ *[ 12, 16, 21 ].map { "#{it} km numa caminhada. Cumprido em 2/5." }, "28 km numa caminhada." ],
      css_select(".stretch__rehearsal p").map { it.text.strip }
  end

  test "a Semana conta para a largada em Consolação e mostra a viagem de seis dias" do
    open_on Date.new(2027, 1, 6), root_url

    assert_select "[data-testid=departure]", text: "Faltam 116 dias para a largada"
    assert_select "[data-testid=weeks] [data-week]", 17
    assert_select "[data-trip] .sr-only", text: "Viagem, 2/5 a 7/5, 127 km"
    assert_select "[data-testid=profile] a", 17
    assert_select "[data-testid=profile] a[href=?]", map_path(place: "luminosa"), text: "Luminosa"
    assert_select "[data-testid=profile] text", text: "A viagem, de 2 a 7 de maio"
  end

  test "antes de 4/1 a Semana mostra a primeira semana e quando ela começa" do
    open_on Date.new(2026, 12, 28), root_url

    assert_select "[data-testid=week] h1", text: "Semana 1 de 17"
    assert_select "[data-testid=week] header p", text: "4 a 10 de janeiro. A semana começa em 4/1."
    assert_select "[data-testid=next-stop]", text: /Andradas\s+Faltam 96,9 km\s+Andradas já é Minas Gerais\.\s*\z/
    assert_select "[data-testid=rehearsals] li", text: /Próximo ensaio\s+Semana 3, a partir de 18\/1: 12 km numa caminhada\./
  end

  # O caso do mockup semana.html.
  test "com o treino atrasado, a semana 7 reduz a longa, e o ensaio espera" do
    walk_on @user, 11.5, on: Date.new(2027, 2, 6)
    open_on Date.new(2027, 2, 15), root_url

    assert_select "[data-testid=week] header p", text: "15 a 21 de fevereiro. Faltam três itens para o carimbo da semana."
    assert_select "[data-testid=challenges] li", 3
    assert_select "[data-testid=challenges] li", text: /Caminhada longa de 13 km\s+O plano pede 16 km\. Reduzida pela sua mais longa do mês, de 11,5 km\.\s+sábado, 20\/2/
    assert_select "[data-testid=challenges] li", text: /No dia seguinte, 6,5 km\s+domingo, 21\/2/
    assert_equal [ "Ensaio desta semana 16 km numa caminhada. O sugerido para você é 13 km. Ele espera.",
      "Ensaio da semana 3 12 km numa caminhada. Ainda dá para cumprir, sem prazo." ],
      css_select("[data-testid=rehearsals] li").map { |item| item.css("h3, p").map(&:text).join(" ").squish }
  end

  test "na viagem a Semana mostra o dia, sem o que cumprir" do
    walk_on @user, 21, on: Date.new(2027, 5, 2)
    walk_on @user, 24, on: Date.new(2027, 5, 3)
    open_on Date.new(2027, 5, 4), root_url

    assert_select "[data-testid=week] h1", text: "Dia da Serra"
    assert_select "[data-testid=challenges]", 0
    assert_select "[data-testid=next-stop]", text: /Campista\s+Faltam 20 km/
    assert_select "[data-trip][aria-current=step]"
  end

  test "com o treino incompleto o perfil pinta os dois trechos andados, o da viagem em azul" do
    walk_on @user, 12, on: Date.new(2027, 1, 9)
    walk_on @user, 21, on: Date.new(2027, 5, 2)
    open_on Date.new(2027, 5, 3), root_url

    assert_select ".route-profile__line", 2
    assert_select ".route-profile__walked", 2
    assert_select ".route-profile__walked--trip", 1
    assert_select ".route-profile__stop--passed", 2
  end

  test "o perfil diz por escrito as cidades já alcançadas" do
    walk_on @user, 97, on: Date.new(2027, 1, 5)
    open_on Date.new(2027, 1, 6), root_url

    assert_equal [ "Andradas, já alcançada" ], css_select("[data-testid=profile] a[aria-label]").map { it["aria-label"] }
    assert_select "[data-testid=profile] a[aria-label]", text: "Andradas"
  end

  test "com o treino completo antes da largada a placa diz quando a viagem começa" do
    52.times { walk_on @user, 10, on: Date.new(2027, 1, 4) + it }

    open_on Date.new(2027, 4, 28), root_url
    assert_select "[data-testid=next-stop]", text: /Próxima parada\s+Paraisópolis\s+A viagem começa em 2\/5/
    assert_select "[data-testid=next-stop]", text: /Falta/, count: 0

    get map_url
    assert_select ".place", text: /Domingo, 2 de maio, 21 km\s+Paraisópolis\s+Próxima parada\. A viagem começa em 2\/5\./
    assert_select ".place", text: /Falta/, count: 0

    open_on Date.new(2027, 5, 2), root_url
    assert_select "[data-testid=next-stop]", text: /Paraisópolis\s+Faltam 21 km/
    assert_select "[data-testid=next-stop]", text: /A viagem começa/, count: 0
  end

  test "a Semana e o Caminho não usam palavra de jogo numa semana comum, numa de ensaio nem na viagem" do
    [ Date.new(2027, 1, 6), Date.new(2027, 2, 15), Date.new(2027, 5, 4) ].each do |date|
      [ root_url, map_url, map_url(place: "luminosa") ].each do |url|
        open_on date, url

        assert_response :success
        css_select("a[href='#{phase_path}']").each(&:remove)   # o link da Fase sai junto com ela
        words = [ css_select("body").text, *css_select("[aria-label]").map { it["aria-label"] }, *css_select("[title]").map { it["title"] } ].join(" ")
        assert_no_match(/\bchefe|\bfase|viajante|missão|região|\bXP\b|nível/i, words, "#{url} em #{date}")
      end
    end
  end

  test "o quadro dos dias mostra a viagem inteira enquanto ela dura" do
    sign_in @user

    %w[ 2027-05-02 2027-05-05 2027-05-07 ].each do |date|
      assert_days "Os dias da viagem", "2027-05-02".."2027-05-07", on: date
    end
  end

  test "no treino e depois da viagem o quadro dos dias vai de segunda a domingo" do
    sign_in @user

    assert_days "Os dias da semana 1", "2027-01-04".."2027-01-10", on: "2026-12-28"
    assert_days "Os dias desta semana", "2027-04-26".."2027-05-02", on: "2027-05-01"
    assert_days "Os dias desta semana", "2027-05-03".."2027-05-09", on: "2027-05-08"
  end

  test "antes de 4/1 a Fase mostra a semana 1, e a caminhada de hoje só entra no histórico" do
    travel_to Date.new(2026, 12, 28).noon
    sign_in @user
    post walks_url, params: { walk: { km: "5", walked_on: "2026-12-28" } }

    get phase_url
    assert_select "[data-testid=hud]", text: /\b0 XP/
    assert_select "[data-testid=phase]", text: %r{0 / 30 km no mapa}
    assert_select "[data-testid=challenges]" do
      assert_select ".eyebrow", text: "Semana 1 de 17 · 4/1 a 10/1 · começa em 4/1"
      assert_select "li", text: /Longa de 10 km/
      assert_select "li", text: /2 caminhadas de 45 min/
      assert_select ".caption", text: "Mochila: 2–3 kg"
    end

    get walks_url
    assert_select ".history-list li", 1
  end

  private
    def open_on(date, url)
      travel_to date.noon
      sign_in @user
      celebrate_all @user
      get url
    end

    def assert_days(title, dates, on:)
      travel_to Date.parse(on).noon
      celebrate_all @user
      get root_url

      assert_select "#days-title", text: title
      assert_equal (Date.parse(dates.begin)..Date.parse(dates.end)).map(&:iso8601), css_select("[data-testid=days] [data-day]").map { it["data-day"] }, on
    end

    def open_all_celebrations
      kinds = []

      while key = @user.reload.next_celebration_key
        get celebration_url
        assert_response :success, key
        kinds << key.split(":").first
        @user.celebrate key
      end

      kinds.uniq.sort
    end

    def open_all_screens(on:)
      travel_to Date.parse(on).noon
      sign_in @user
      celebrate_all @user

      SCREENS.each do |screen|
        get url_for([ screen ])
        assert_response :success, "#{screen} em #{on}"
        assert_no_match(/austral|três torres|patagônia/i, css_select("body").text, "#{screen} em #{on}")
      end
    end
end
