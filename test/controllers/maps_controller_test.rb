require "test_helper"

class MapsControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-10"   # semana 1 da Região Alfa; 2 km andados valem 1 km no mapa
    sign_in :viajante
    @user = users(:viajante)
  end

  # O quadro da cidade

  test "sem escolha abre na próxima parada, com os km de verdade que faltam" do
    get map_url

    assert_response :success
    assert_place "Marco A1", /km 4 no mapa\s+Marco A1\s+Próxima parada\. Faltam 8 km\.\s+História do marco A1\./
  end

  test "o endereço com uma cidade abre o quadro dela" do
    get map_url(place: "b2_mark")

    assert_place "Marco B2", /Terça, 5 de fevereiro, 40 km\s+Marco B2\s+História do marco B2\./
    assert_equal [ [ "Onde dormir", "Pousada B2" ], [ "Apoio no trecho", "Bar B2" ], [ "Relevo do dia", "900 m" ] ], tips
  end

  test "a pousada indicada vem primeiro, e as outras depois dela" do
    change_landmark("b2_mark") { it["recommended"] = "Pousada indicada" }

    get map_url(place: "b2_mark")

    assert_equal [ "A indicada: Pousada indicada", "Outras opções: Pousada B2" ], css_select(".place section:first-of-type p").map { it.text.squish }
  end

  test "cidade só com história não tem título vazio, nem a que perdeu uma das dicas" do
    get map_url(place: "a2_mark")
    assert_place "Marco A2", /\Akm 15 no mapa\s+Marco A2\s+História do marco A2\.\z/
    assert_empty tips

    change_landmark("b2_mark") { it.delete("support") }
    get map_url(place: "b2_mark")
    assert_equal [ "Onde dormir", "Relevo do dia" ], tips.map(&:first)
  end

  test "cidade sem história mostra só o nome e quando" do
    change_landmark("a2_mark") { it.delete("story") }

    get map_url(place: "a2_mark")

    assert_place "Marco A2", /\Akm 15 no mapa\s+Marco A2\z/
  end

  test "a partida tem o quadro dela, só com a história" do
    get map_url(place: "start")

    assert_place "Partida Alfa", /\AA partida\s+Partida Alfa\s+História da partida\.\z/
    assert_empty tips
    assert_select "[data-testid=profile] a[aria-current=true]", { text: "Partida Alfa", count: 1 }
    assert_select ".stretch a[aria-current]", 0
  end

  test "cidade que não existe abre na próxima parada" do
    [ { place: "xyz" }, { place: "" }, { place: [ "a2_mark" ] }, { place: { a: "b" } } ].each do |params|
      get map_url(params)

      assert_response :success
      assert_place "Marco A1", /Próxima parada/
    end
  end

  test "com a rota completa abre na última cidade, sem próxima parada" do
    travel_whole_world @user

    get map_url

    assert_place "Marco B2", /Marco B2\s+Você chegou\./
    assert_select "main", text: /\bagora\b|Próxima parada|Falta/, count: 0
    assert_select ".stretch[data-state=current]", 0
  end

  test "terminada sem a rota completa, abre na última cidade alcançada, sem próxima parada nem agora" do
    walk_on @user, 8, on: Date.new(2030, 1, 9)
    walk_on @user, 35, on: Date.new(2030, 2, 4)
    travel_to Date.new(2030, 4, 1).noon

    get map_url
    assert_place "Marco A1", /\Akm 4 no mapa\s+Marco A1\s+História do marco A1\.\z/
    assert_equal [ "walked", "ahead", "trip" ], css_select(".stretch").map { it["data-state"] }
    assert_select "main", text: /\bagora\b|Próxima parada|Falta|Você está aqui|sem prazo|Ele espera/, count: 0
    assert_select "[data-testid=profile] text", text: "Seus km até o fim"

    get map_url(place: "b2_mark")
    assert_place "Marco B2", /Marco B2\s+História do marco B2/
  end

  test "terminada com a rota completa, abre na última cidade, onde você chegou" do
    travel_whole_world @user
    travel_to Date.new(2030, 4, 1).noon

    get map_url

    assert_place "Marco B2", /Marco B2\s+Você chegou\./
    assert_select "[data-testid=profile] text", text: "Seus km até o fim"
  end

  test "terminada sem nenhuma cidade alcançada, abre na partida" do
    travel_to Date.new(2030, 4, 1).noon

    get map_url

    assert_place "Partida Alfa", /\AA partida\s+Partida Alfa/
  end

  test "com o treino completo antes da largada, diz quando a viagem começa" do
    travel_to Date.new(2030, 1, 16).noon
    6.times { walk_on @user, 10, on: Date.new(2030, 1, 7 + it) }

    get map_url
    assert_place "Marco B2", /Próxima parada\. A viagem começa em 4\/2\./
    assert_select "[data-testid=place]", text: /Falta/, count: 0

    travel_to Date.new(2030, 2, 4).noon
    get map_url
    assert_place "Marco B2", /Próxima parada\. Faltam 40 km\./
  end

  # O frame

  test "o quadro, o perfil e a lista ficam no mesmo frame, e o endereço acompanha" do
    get map_url(place: "a2_mark")

    assert_select "turbo-frame#place[data-turbo-action=advance]", 1 do
      assert_select "[data-testid=profile] a[aria-current=true]", { text: "Marco A2", count: 1 }
      assert_select "[data-testid=place]", 1
      assert_select ".stretch a[aria-current=true]", { text: /Marco A2/, count: 1 }
    end
  end

  test "o nome da cidade só recebe o foco quando ela é trocada na própria tela" do
    get map_url(place: "a2_mark")
    assert_select "[data-controller=focus]", 0

    get map_url(place: "a2_mark"), headers: { "Turbo-Frame" => "place" }
    assert_select "h1[data-controller=focus][tabindex='-1']", text: "Marco A2"
  end

  # Os trechos

  test "um trecho por parte do treino e um para a viagem inteira" do
    get map_url

    assert_equal [ "Fase A1", "Fase A2", "A viagem, até Marco B2" ], css_select(".stretch h2").map { it.text.strip }
    assert_equal [ "ahead", "current", "trip" ], css_select(".stretch").map { it["data-state"] }
    assert_select ".stretch[data-state=current]", text: /Semanas 1 a 4, semana 1 agora\s+Foco A2/
    assert_select ".stretch[data-state=trip]", text: /De 4 a 5 de fevereiro, 70 km a pé\s+Cada km caminhado é um km no mapa/
    assert_equal [ "Você está aqui" ], css_select("main").text.scan(/você está aqui/i)
  end

  test "cada cidade da lista é um link, com o km no mapa ou o dia da viagem" do
    get map_url

    assert_equal [ [ "Marco A1 km 4", map_path(place: "a1_mark") ], [ "Marco A2 km 15", map_path(place: "a2_mark") ], [ "Marco B2 ter 5/2, 40 km", map_path(place: "b2_mark") ] ],
      css_select(".stretch li a").map { [ it.text.squish, it["href"] ] }
  end

  test "cidade alcançada fica carimbada" do
    walk_on @user, 10, on: Date.new(2030, 1, 8)   # km 5 no mapa: passou do Marco A1

    get map_url

    assert_equal [ "Marco A1 carimbada" ], css_select(".stretch li[data-reached=true]").map { it.text.squish }
    assert_equal [ "walked", "current", "trip" ], css_select(".stretch").map { it["data-state"] }
    assert_place "Marco A2", /Próxima parada\. Faltam 20 km\./
  end

  test "na viagem, a cidade pulada no treino não fica carimbada, e o trecho dela não fica andado" do
    travel_to Date.new(2030, 2, 4).noon

    get map_url

    assert_select ".stretch li[data-reached=true]", 0
    assert_equal [ "ahead", "ahead", "current" ], css_select(".stretch").map { it["data-state"] }
    assert_select ".stretch[data-state=current]", text: /De 4 a 5 de fevereiro, 70 km a pé, dia 1 agora/
  end

  test "o trecho diz a semana de agora, e a viagem o dia dela" do
    assert_period "Semanas 1 a 4, semana 3 agora", on: "2030-01-27"
    assert_period "Semanas 1 a 4, semana 4 agora", on: "2030-01-28"
    assert_period "De 4 a 5 de fevereiro, 70 km a pé, dia 2 agora", on: "2030-02-05"
  end

  test "sem semana nem dia em curso, o trecho atual não diz o agora" do
    assert_period "Semanas 1 a 4", on: "2030-01-06"
    assert_period "De 4 a 5 de fevereiro, 70 km a pé", on: "2030-02-06"
  end

  test "o ensaio do trecho antes da semana dele, acima do sugerido e cumprido" do
    assert_rehearsal "12 km numa caminhada, a partir de 21/1.", symbol: "rehearsal", on: "2030-01-10"

    assert_rehearsal "12 km numa caminhada. O sugerido para você é 3 km. Ele espera.", symbol: "rehearsal", on: "2030-01-22"

    walk_on @user, 12, on: Date.new(2030, 1, 23)
    assert_rehearsal "12 km numa caminhada. Cumprido em 23/1.", symbol: "rehearsal-only", on: "2030-01-24"
  end

  test "na viagem o ensaio que faltou não é pedido" do
    assert_rehearsal "12 km numa caminhada.", symbol: "rehearsal", on: "2030-02-04"
  end

  # O plano

  test "o plano fica fechado, fora do frame, com uma linha por semana" do
    get map_url

    assert_select "details.plan:not([open])", 1 do
      assert_select "summary", text: "O plano, semana por semana"
      assert_equal [ "Semana", "Começa em", "Longa", "No dia seguinte", "Curtas", "Mochila", "Nota" ], css_select(".plan thead th[scope=col]").map(&:text)
      assert_equal [ "1", "2", "3", "4" ], css_select(".plan tbody th[scope=row]").map(&:text)
      assert_equal [ "3" ], css_select(".plan .plan__rehearsal th").map(&:text)
    end
    assert_equal [ "2", "14/1", "3 km", "2 km", "Curtas 2", "Sem carga", "Lembrete 2" ], plan_rows.second
    assert_equal [ "1", "7/1", "3 km", "", "Curtas 1", "Sem carga", "" ], plan_rows.first
    assert_select "turbo-frame .plan", 0
  end

  # Mundos sem alguma das partes

  test "mundo sem semanas de treino não mostra o plano" do
    World.current = World.new([ world_data("02_beta") ])

    get map_url

    assert_response :success
    assert_select ".plan", 0
  end

  test "abre num mundo sem peregrinação, sem viagem, sem partida e sem cidades" do
    alpha = world_data("01_alpha")
    without_landmarks = alpha.merge("phases" => alpha["phases"].map { it.except("landmarks") })

    [ alpha, alpha.except("start_name"), without_landmarks, world_data("02_beta") ].each do |data|
      World.current = World.new([ data ])

      [ nil, "start", "a2_mark" ].each do |place|
        get map_url(place: place)

        assert_response :success
        assert_select "[data-testid=profile]", 0
        assert_select ".stretch"
      end
    end

    World.current = World.new([ without_landmarks ])
    get map_url
    assert_select "[data-testid=place], .stretch ul", 0
  end

  test "o endereço antigo da Fase leva ao Caminho, e sem login pede para entrar" do
    get "/phase"
    assert_redirected_to map_url

    delete session_url
    get "/phase"
    follow_redirect!
    assert_redirected_to new_session_url
  end

  private
    def assert_place(name, text)
      assert_select "[data-testid=place] h1", text: name
      assert_match text, css_select("[data-testid=place]").text.strip
    end

    # Cada título do quadro com o texto dele.
    def tips
      css_select("[data-testid=place] section").map { |tip| [ tip.at("h2").text.strip, tip.css("p").text.squish ] }
    end

    def plan_rows = css_select(".plan tbody tr").map { |row| row.css("th, td").map { it.text.strip } }

    def assert_period(text, on:)
      travel_to Date.parse(on).noon
      get map_url

      assert_select ".stretch[data-state=current] .stretch__period", text: text
    end

    def assert_rehearsal(text, symbol:, on:)
      travel_to Date.parse(on).noon
      get map_url

      assert_select ".stretch__rehearsal", 1 do
        assert_select "h3", text: "Ensaio da semana 3"
        assert_select "p", text: text
        assert_select ".week-symbol--#{symbol}"
      end
    end

    def change_landmark(key)
      regions = [ world_data("01_alpha"), world_data("02_beta") ]
      yield regions.flat_map { it["phases"] }.flat_map { it["landmarks"].to_a }.find { it["key"] == key }
      World.current = World.new(regions)
    end
end
