require "test_helper"

class DashboardsControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-16"   # quarta-feira da semana 2 da Região Alfa
    sign_in :viajante
    @user = users(:viajante)
  end

  test "painel é a página inicial" do
    open_dashboard

    assert_response :success
    assert_select "title", "Painel · Léguas"
    assert_select "[data-testid=dashboard]"
    assert_select "h1", 1
  end

  test "topo com os links das telas, sem a navegação de baixo" do
    open_dashboard

    assert_select "nav[aria-label=?]", "Navegação principal", count: 0
    assert_select "nav[aria-label=?]", "Telas do jogo" do
      { "Fase" => phase_path, "Mapa" => map_path, "Diário" => journal_path, "Troféus" => trophies_path,
        "Histórico" => walks_path, "Perfil" => edit_profile_path, "Menu" => menu_path }.each do |name, path|
        assert_select "a[href=?]", path, text: name
      end
    end
  end

  test "comemoração pendente aparece antes do painel, e o aviso de XP vai junto" do
    travel_to Date.new(2030, 1, 21).noon
    post walks_url, params: { walk: { km: "2", walked_on: Date.current.iso8601 } }

    get root_url
    assert_redirected_to celebration_url
    follow_redirect!

    assert_select "h1", text: /Um chefe apareceu!/
    assert_select ".flash--notice", text: /\A\+\d+ XP/
  end

  test "conta os dias para a largada" do
    open_dashboard

    assert_select "[data-testid=departure]", text: "Faltam 19 dias para a largada · seg 4/2"
  end

  test "na véspera falta 1 dia; no dia da largada e depois a contagem some" do
    travel_to Date.new(2030, 2, 3).noon
    open_dashboard
    assert_select "[data-testid=departure]", text: /\AFalta 1 dia para a largada/

    [ Date.new(2030, 2, 4), Date.new(2030, 2, 10) ].each do |date|
      travel_to date.noon
      open_dashboard
      assert_select "[data-testid=departure]", 0
    end
  end

  test "sem Strava ligado mostra o botão de conectar" do
    open_dashboard

    assert_select "[data-testid=strava]" do
      assert_select "a[href=?]", new_strava_connection_path, text: "Conectar com Strava"
      assert_select "button", 0
    end
  end

  test "com Strava ligado mostra a última busca e o Buscar agora, sem o interruptor de escrita" do
    @user.create_strava_connection!(athlete_id: 1, access_token: "t", refresh_token: "r", expires_at: 1.hour.from_now,
      scopes: "read,activity:read_all,activity:write", synced_at: 4.minutes.ago)

    open_dashboard

    assert_select "[data-testid=strava]" do
      assert_select "*", text: /Última busca no Strava: há 4 minutos/
      assert_select "button", text: "Buscar agora"
      assert_select "input[type=checkbox]", 0
      assert_select "a[href=?]", new_strava_connection_path, count: 0
    end
  end

  test "mostra a semana pela data de hoje" do
    open_dashboard

    assert_select "[data-testid=week]" do
      assert_select ".eyebrow", text: "Fase 2 · Fase A2 · Foco A2"
      assert_select "h1", text: "Semana 2 de 4"
      assert_select "*", text: "14/1 a 20/1"
      assert_select "*", text: /Mochila: Sem carga/
      assert_select "*", text: /Lembrete 2/
    end
  end

  test "antes do começo mostra a semana 1 esperando" do
    travel_to Date.new(2030, 1, 1).noon
    walk_on @user, 9, on: Date.new(2030, 1, 1), minutes: 50

    open_dashboard

    assert_select "[data-testid=week]" do
      assert_select "h1", text: "Semana 1 de 4"
      assert_select "*", text: "7/1 a 13/1 · começa em 7/1"
      assert_select "[data-done=true]", 0
    end
    assert_select "[data-day]", 7
    assert_select "[data-day='2030-01-07']"
    assert_select "#days-title", text: "Os dias da semana 1"
    assert_select "[data-day][aria-current=date]", 0
    assert_select "[data-day]", text: /km/, count: 0
    assert_select "[data-testid=map]", text: /Você andou 0 km/
    assert_select "[data-place='Marco A1']", text: /próximo marco, faltam 8 km/
  end

  test "antes do começo nenhuma semana é a atual na faixa" do
    travel_to Date.new(2030, 1, 6).noon
    open_dashboard
    assert_select "[data-testid=weeks]" do
      assert_select "[aria-current=step]", 0
      assert_select ".week-column--current", 0
      assert_select "[data-week='1'] .sr-only", text: "Semana 1, 7/1 a 13/1, longa de 3 km"
    end

    travel_to Date.new(2030, 1, 7).noon
    open_dashboard
    assert_select "#days-title", text: "Os dias desta semana"
    assert_select "[data-week='1'].week-column--current[aria-current=step]", text: /você está aqui/
  end

  test "depois da última semana não quebra" do
    travel_to Date.new(2030, 2, 10).noon

    open_dashboard

    assert_response :success
    assert_select "[data-testid=challenges]", 0
    assert_select "[data-testid=week] h1", text: "Fase B1"
    assert_select "[data-day]", 7
    assert_select "[data-day='2030-02-10'][aria-current=date]"
    assert_select "[data-testid=map]"
    assert_select "[data-testid=weeks]"
  end

  test "mundo sem viagem abre sem a contagem e sem a coluna dela" do
    World.current = World.new([ world_data("01_alpha") ])
    travel_to Date.new(2030, 1, 1).noon

    open_dashboard

    assert_response :success
    assert_select "[data-testid=departure]", 0
    assert_select "[data-week]", 4
    assert_select "[data-trip]", 0
  end

  test "com o mundo inteiro andado o painel diz que chegou ao fim" do
    travel_whole_world @user

    open_dashboard

    assert_select "[data-testid=week]", text: /fim do mundo conhecido/
    assert_select "[data-testid=map]", text: /próximo marco/, count: 0
  end

  test "desafio não feito mostra o dia previsto ou a contagem" do
    open_dashboard

    assert_select "[data-testid=challenges]" do
      assert_select "[data-done=false]", text: /Longa de 3 km.*sábado 19\/1/m
      assert_select "[data-done=false]", text: /No dia seguinte, 2 km.*domingo 20\/1/m
      assert_select "[data-done=false]", text: /2 caminhadas de 40 min.*0 de 2/m
      assert_select "[data-done=false]", text: /1 sessão de escada.*0 de 1/m
    end
  end

  test "a semana pode dizer outro dia para a longa, e o dia seguinte vai junto" do
    change_a2 { it["weeks"].second["long_walk_weekday"] = 3 }

    open_dashboard

    assert_challenge_states "quinta 17/1", "sexta 18/1"
  end

  test "com a longa feita na quarta, o dia seguinte é quinta, até a quinta passar" do
    walk_on @user, 4, on: Date.new(2030, 1, 16)
    open_dashboard
    assert_challenge_states "feito", "quinta 17/1"

    travel_to Date.new(2030, 1, 17).noon
    open_dashboard
    assert_challenge_states "feito", "quinta 17/1"

    travel_to Date.new(2030, 1, 18).noon
    open_dashboard
    assert_challenge_states "feito", "por fazer"
  end

  test "no domingo sem longa, os dois ficam por fazer, sem data" do
    travel_to Date.new(2030, 1, 20).noon

    open_dashboard

    assert_challenge_states "por fazer", "por fazer"
  end

  test "longa feita no domingo: o dia seguinte cai fora da semana e fica por fazer" do
    travel_to Date.new(2030, 1, 20).noon
    walk_on @user, 4, on: Date.new(2030, 1, 20)

    open_dashboard

    assert_challenge_states "feito", "por fazer"
  end

  test "desafio feito e desafio pela metade" do
    walk_on @user, 4, on: Date.new(2030, 1, 14)
    walk_on @user, 1, on: Date.new(2030, 1, 15), minutes: 45

    open_dashboard

    assert_select "[data-testid=challenges]" do
      assert_select "[data-done=true]", text: /Longa de 3 km.*feito/m do |rows|
        assert_no_match(/sábado/, rows.first.text)
      end
      assert_select "[data-done=false]", text: /2 caminhadas de 40 min.*1 de 2/m
    end
    assert_select "[data-testid=week]", text: /Completar os desafios vale o carimbo/
  end

  test "semana completa mostra o carimbo ganho" do
    travel_to Date.new(2030, 1, 13).noon
    2.times { walk_on @user, 1, on: Date.new(2030, 1, 8 + it), minutes: 45 }
    walk_on @user, 3, on: Date.new(2030, 1, 12)

    open_dashboard

    assert_select "[data-testid=week]", text: /Carimbo da semana conquistado/
    assert_select "[data-testid=week]", text: /Completar os desafios/, count: 0
    assert_select "[data-week='1'] img[src*='art/seals/week']"
  end

  test "avisa quando a longa foi reduzida" do
    change_a2 { it["weeks"].second["challenges"]["long_walk"]["km"] = 19 }
    walk_on @user, 12.5, on: Date.new(2030, 1, 10)

    open_dashboard

    assert_select "[data-testid=challenges] li", text: /Longa de 14,5 km/ do
      assert_select ".caption", text: "plano: 19 km; sugerida pela sua mais longa do mês"
    end
  end

  test "chefe que ainda não apareceu: a semana e o dia, sem o nome" do
    open_dashboard

    assert_select "[data-testid=boss]", text: "O chefe desta fase aparece na semana 3, em 21/1"
    assert_no_match "Chefe A2", css_select("main").text
  end

  test "avisa quando o chefe está acima da longa sugerida" do
    travel_to Date.new(2030, 1, 23).noon

    open_dashboard

    assert_select "[data-testid=week] [data-testid=boss]",
      text: /Chefe A2.*O chefe pede uma caminhada de 12 km; o sugerido para esta semana é 3 km\. Ele espera\./m
  end

  test "chefe de fase anterior que ainda espera aparece no bloco da semana" do
    travel_to Date.new(2030, 2, 10).noon

    open_dashboard

    assert_select "[data-testid=week] [data-testid=waiting-boss]", text: "Ainda à sua espera: Chefe A2. x"
  end

  test "mostra a caminhada no dia certo" do
    walk_on @user, 5.2, on: Date.new(2030, 1, 15), minutes: 58

    open_dashboard

    assert_select "[data-day]", 7
    assert_select "[data-day='2030-01-15']", text: /ter 15.*5,2 km · 58 min/im
    assert_select "[data-day]", text: /km/, count: 1
  end

  test "duas caminhadas no mesmo dia aparecem as duas, e a sem tempo só com os km" do
    walk_on @user, 3, on: Date.new(2030, 1, 14), minutes: 65
    walk_on @user, 2, on: Date.new(2030, 1, 14)

    open_dashboard

    assert_select "[data-day='2030-01-14'] li", 2
    assert_select "[data-day='2030-01-14'] li", text: "3 km · 1h05"
    assert_select "[data-day='2030-01-14'] li", text: "2 km"
  end

  test "hoje fica marcado, e os dias que ainda vêm ficam vazios" do
    open_dashboard

    assert_select "[data-day][aria-current=date]", 1
    assert_select "[data-day='2030-01-16'][aria-current=date]", text: /qua 16.*hoje/im
    assert_select "[data-day='2030-01-19']" do |days|
      assert_equal "Sáb 19", days.first.text.squish
    end
  end

  test "mapa com a partida, os marcos das duas regiões e os dias da viagem" do
    open_dashboard

    assert_equal [ "Partida Alfa", "Marco A1", "Marco A2", "Marco B2" ], css_select("[data-testid=map] [data-place]").map { it["data-place"] }
    assert_select "[data-place='Partida Alfa'][aria-current=location]", text: /você está aqui/
    assert_select "[data-place='Marco A1']", text: /próximo marco, faltam 8 km/
    assert_select "[data-place='Marco B2']", text: /ter 5\/2/
  end

  test "mapa mostra os km andados de verdade e marca os marcos alcançados" do
    walk_on @user, 10, on: Date.new(2030, 1, 8)   # km 5 no mapa: passou do Marco A1

    open_dashboard

    assert_select "[data-testid=map]", text: /Você andou 10 km/
    assert_select "[data-place][data-reached=true]", 2
    assert_select "[data-place='Marco A1'][data-reached=true][aria-current=location]", text: /você está aqui/
    assert_select "[data-place='Marco A2'][data-reached=false]", text: /próximo marco, faltam 20 km/
    assert_select "[data-place][aria-current=location]", 1
  end

  test "na viagem, quem não terminou o treino está no fim da região 1, sem ganhar os marcos que pulou" do
    travel_to Date.new(2030, 2, 4).noon

    open_dashboard

    assert_select "[data-place='Marco A2'][aria-current=location][data-reached=false]"
    assert_select "[data-place='Marco B2']", text: /próximo marco, faltam 40 km/
  end

  test "no fim da região 1 antes da viagem, o primeiro marco dela mostra só o dia e os km" do
    6.times { walk_on @user, 10, on: Date.new(2030, 1, 7 + it) }

    open_dashboard

    assert_select "[data-place='Marco A2'][aria-current=location][data-reached=true]"
    assert_select "[data-place='Marco B2'] .place__notes", text: "ter 5/2, 40 km"
    assert_select "[data-testid=map]", text: /próximo marco/, count: 0

    travel_to Date.new(2030, 2, 4).noon
    open_dashboard
    assert_select "[data-place='Marco B2']", text: /próximo marco, faltam 40 km/
  end

  test "cada cidade abre a história dela, uma de cada vez, começando pela partida" do
    open_dashboard

    assert_select "[data-testid=map] details[name=place]:not([open])", 4
    assert_select "[data-place='Partida Alfa'] details" do
      assert_select "summary .place__name", text: "Partida Alfa"
      assert_select ".place__story", text: "História da partida."
    end
    assert_select "[data-place='Marco A2'] details .place__story", text: "História do marco A2."
  end

  test "as dicas aparecem só nas cidades da viagem, com os rótulos" do
    open_dashboard

    assert_select "[data-testid=map] dl", 1
    assert_select "[data-place='Marco B2'] details dl" do
      assert_equal [ "Onde dormir", "Apoio no trecho", "Altitude e relevo" ], css_select("[data-place='Marco B2'] dt").map { it.text.strip }
      assert_equal [ "Pousada B2", "Bar B2", "900 m" ], css_select("[data-place='Marco B2'] dd").map { it.text.strip }
    end
  end

  test "dica que falta não deixa rótulo vazio" do
    change_landmark("b2_mark") { it.delete("support") }

    open_dashboard

    assert_equal [ "Onde dormir", "Altitude e relevo" ], css_select("[data-place='Marco B2'] dt").map { it.text.strip }
  end

  test "a pousada indicada vem primeiro, em destaque, e as que já estavam viram outras opções" do
    change_landmark("b2_mark") { it["recommended"] = "Pousada indicada" }

    open_dashboard

    assert_equal [ "Indicação de quem fez o caminho", "Outras opções para dormir", "Apoio no trecho", "Altitude e relevo" ],
      css_select("[data-place='Marco B2'] dt").map { it.text.strip }
    assert_equal [ "Pousada indicada", "Pousada B2" ], css_select("[data-place='Marco B2'] dd").first(2).map { it.text.strip }
    assert_select "dt.place__recommended", count: 1, text: "Indicação de quem fez o caminho"
  end

  test "cidade sem história é só uma linha, sem botão" do
    change_landmark("b2_mark") { it.delete("story") }

    open_dashboard

    assert_select "[data-place='Marco B2'] .place__name", text: "Marco B2"
    assert_select "[data-place='Marco B2'] .place__notes", text: /ter 5\/2/
    assert_select "[data-place='Marco B2'] details", 0
  end

  test "só o próximo marco adianta a primeira frase da história" do
    change_landmark("a1_mark") { it["story"] = "Fica a 1.663 m de altitude. O resto só abrindo." }

    open_dashboard

    assert_select ".place__teaser", 1
    assert_select "[data-place='Marco A1'] summary .place__teaser", text: "Fica a 1.663 m de altitude."
    assert_select "[data-place='Marco A1'] .place__story", text: "Fica a 1.663 m de altitude. O resto só abrindo."
  end

  test "faixa com uma coluna por semana e a da viagem no fim" do
    travel_to Date.new(2030, 1, 30).noon

    open_dashboard

    assert_select "[data-testid=weeks]" do
      assert_select "[data-week]", 4
      assert_select "[data-week='3']", text: /Semana 3, 21\/1 a 27\/1, longa de 3 km, semana de chefe/
      assert_select "[data-week='4'][aria-current=step]", text: /Semana 4, 28\/1 a 3\/2, longa de 3 km, alívio, você está aqui/
      assert_select "[aria-current=step]", 1
      assert_select "li:last-child[data-trip]", text: /Viagem, 4\/2 a 5\/2, 70 km/
      assert_select "*", text: /Laranja: chefe da fase/
    end
  end

  test "na viagem quem está marcada é a coluna dela" do
    travel_to Date.new(2030, 2, 5).noon

    open_dashboard

    assert_select "[data-trip][aria-current=step]"
    assert_select "[data-week][aria-current=step]", 0
  end

  private
    # O painel só abre com as comemorações vistas.
    def open_dashboard
      celebrate_all @user
      get root_url
    end

    # O estado da longa e o do dia seguinte, os dois primeiros da lista.
    def assert_challenge_states(*states)
      assert_equal states, css_select("[data-testid=challenges] .challenge__state").first(2).map { it.text.strip }
    end

    def change_a2
      change_world { |alpha, _| yield alpha["phases"].second }
    end

    def change_landmark(key)
      change_world do |*regions|
        yield regions.flat_map { it["phases"] }.flat_map { it["landmarks"].to_a }.find { it["key"] == key }
      end
    end

    # Entrega o YAML das duas regiões para o teste mudar antes de montar o mundo.
    def change_world
      regions = [ world_data("01_alpha"), world_data("02_beta") ]
      yield(*regions)
      World.current = World.new(regions)
    end
end
