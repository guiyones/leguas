require "test_helper"

class DashboardsControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-16"   # quarta-feira da semana 2 da Região Alfa
    sign_in :viajante
    @user = users(:viajante)
  end

  test "a Semana é a página inicial" do
    open_dashboard

    assert_response :success
    assert_select "title", "Semana · Rumo"
    assert_select "[data-testid=dashboard]"
    assert_select "h1", 1
  end

  test "a tela não fala em XP, nível, missão, fase nem chefe" do
    [ Date.new(2030, 1, 16), Date.new(2030, 1, 23) ].each do |date|
      travel_to date.noon
      open_dashboard

      assert_no_match(/\bXP\b|nível|missão|chefe da|desta fase|viajante|região/i, css_select("body").text)
    end
  end

  test "comemoração pendente aparece antes do painel, e o aviso espera por ele" do
    travel_to Date.new(2030, 1, 21).noon
    post walks_url, params: { walk: { km: "12", walked_on: Date.current.iso8601 } }

    get root_url
    assert_redirected_to celebration_url
    follow_redirect!

    assert_select "h1", text: "Duas conquistas de uma vez"
    assert_select ".flash", 0

    celebrate_all users(:viajante)
    get root_url
    assert_select ".flash--notice", text: "Caminhada registrada."
  end

  test "conta os dias para a largada" do
    open_dashboard
    assert_select "[data-testid=departure]", text: "Faltam 19 dias para a largada"

    travel_to Date.new(2030, 2, 3).noon
    open_dashboard
    assert_select "[data-testid=departure]", text: "Falta 1 dia para a largada"

    [ Date.new(2030, 2, 4), Date.new(2030, 2, 10) ].each do |date|
      travel_to date.noon
      open_dashboard
      assert_select "[data-testid=departure]", 0
    end
  end

  test "mostra a semana pela data de hoje" do
    open_dashboard

    assert_select "[data-testid=week]" do
      assert_select "h1", text: "Semana 2 de 4"
      assert_select "header p", text: "14 a 20 de janeiro. Faltam quatro itens para o carimbo da semana."
      assert_select "dt", text: "Mochila"
      assert_select "dd", text: "Sem carga"
      assert_select "dt", text: "Nota"
      assert_select "dd", text: "Lembrete 2"
    end
  end

  test "semana sem nota nem mochila não deixa rótulo vazio" do
    change_a2 { it["weeks"].second.except!("note", "load") }

    open_dashboard

    assert_select "[data-testid=week]"
    assert_select "[data-testid=week] dl", 0
  end

  test "antes do começo mostra a semana 1 esperando" do
    travel_to Date.new(2030, 1, 1).noon
    walk_on @user, 9, on: Date.new(2030, 1, 1), minutes: 50

    open_dashboard

    assert_select "[data-testid=week]" do
      assert_select "h1", text: "Semana 1 de 4"
      assert_select "header p", text: "7 a 13 de janeiro. A semana começa em 7/1."
      assert_select "[data-done=true]", 0
    end
    assert_select "[data-day]", 7
    assert_select "[data-day='2030-01-07']"
    assert_select "#days-title", text: "Os dias da semana 1"
    assert_select "[data-day][aria-current=date]", 0
    assert_select "[data-day]", text: /km/, count: 0
    assert_select "[data-testid=next-stop]", text: /Marco A1\s+Faltam 8 km/
  end

  test "antes do começo nenhuma semana é a atual na faixa" do
    travel_to Date.new(2030, 1, 6).noon
    open_dashboard
    assert_select "[data-testid=weeks]" do
      assert_select "[aria-current=step]", 0
      assert_select "[data-week='1'] .sr-only", text: "Semana 1, 7/1 a 13/1, longa de 3 km"
    end

    travel_to Date.new(2030, 1, 7).noon
    open_dashboard
    assert_select "#days-title", text: "Os dias desta semana"
    assert_select "[data-week='1'][aria-current=step]", text: /você está aqui/
  end

  test "depois da última semana não quebra" do
    travel_to Date.new(2030, 2, 10).noon

    open_dashboard

    assert_response :success
    assert_select "[data-testid=challenges]", 0
    assert_select "[data-testid=week] h1", text: "Fase B1"
    assert_select "[data-day]", 7
    assert_select "[data-day='2030-02-10'][aria-current=date]"
    assert_select "[data-testid=next-stop]"
    assert_select "[data-testid=weeks]"
  end

  test "terminada, a Semana mostra os números e os dias da viagem, sem pedir nada" do
    walk_on @user, BigDecimal("31.2"), on: Date.new(2030, 1, 9)
    walk_on @user, 12, on: Date.new(2030, 1, 22)
    walk_on @user, BigDecimal("30.5"), on: Date.new(2030, 2, 4)
    2.times { walk_on @user, 9, on: Date.new(2030, 2, 5), minutes: 100 }
    travel_to Date.new(2030, 4, 1).noon

    open_dashboard

    assert_select "[data-testid=finished]" do
      assert_select "h1", text: "Peregrinação terminada"
      assert_select "p", text: "Caminho Alfa, de 4 a 5 de fevereiro de 2030"
      assert_equal [ "andados na viagem, numa rota de 70 48,5 km", "de treino 43,2 km", "semanas com carimbo 0 de 4", "ensaios cumpridos 1 de 3" ],
        css_select("[data-testid=finished] dl div").map { it.text.squish }
      assert_equal [ "Seg 4 30,5 km", "Ter 5 18 km" ], css_select("[data-day]").map { it.text.squish }
      assert_select ".week-day--walked", 2
      assert_select "a[href=?]", credential_path, text: "Ver na Credencial"
    end
    assert_select "h1", 1
    assert_select "[data-testid=week], [data-testid=challenges], [data-testid=next-stop], [data-testid=rehearsals], [data-testid=weeks]", 0
    assert_select "[data-testid=profile] text", text: "Seus km até o fim"
    assert_select "[data-testid=profile] text", text: "Você está aqui", count: 0
    assert_select "[data-testid=profile] svg[aria-label*='Seus km vão até o km 78,5 de 100']"
  end

  test "terminada sem nada andado, a Semana abre com zeros e os dias vazios" do
    travel_to Date.new(2030, 4, 1).noon

    open_dashboard

    assert_equal [ "0 km", "0 km", "0 de 4", "0 de 3" ], css_select("[data-testid=finished] dd").map(&:text)
    assert_equal [ "Seg 4", "Ter 5" ], css_select("[data-day]").map { it.text.squish }
    assert_select ".week-day--walked", 0
  end

  test "terminada, a Semana ainda busca sozinha no Strava" do
    @user.create_strava_connection!(athlete_id: 1, access_token: "t", refresh_token: "r", expires_at: 1.hour.from_now, scopes: "read,activity:read_all")
    travel_to Date.new(2030, 4, 1).noon

    open_dashboard

    assert_select "[data-controller=strava-sync]"
  end

  test "com a próxima montada, a Semana já é a dela" do
    play_two_test_worlds on: "2030-04-01"

    open_dashboard

    assert_select "[data-testid=finished]", 0
    assert_select "[data-testid=week] h1", text: "Semana 1 de 2"
    assert_select "[data-testid=departure]", text: "Faltam 28 dias para a largada"
  end

  test "mundo sem viagem nem peregrinação abre sem a contagem, sem a coluna dela e sem o perfil" do
    World.current = World.new([ world_data("01_alpha") ])
    travel_to Date.new(2030, 1, 1).noon

    open_dashboard

    assert_response :success
    assert_select "[data-testid=departure]", 0
    assert_select "[data-week]", 4
    assert_select "[data-trip]", 0
    assert_select "[data-testid=profile]", 0
  end

  test "com a rota inteira andada a tela diz que ele chegou, sem pedir mais km" do
    travel_whole_world @user

    open_dashboard

    assert_select "[data-testid=week]", text: /A rota inteira está andada/
    assert_select "[data-testid=next-stop]", text: /Você chegou\s+Marco B2/ do
      assert_select "*", text: /Falta/, count: 0
    end
  end

  test "desafio não feito mostra o dia previsto ou a contagem" do
    open_dashboard

    assert_select "[data-testid=challenges]" do
      assert_select "[data-done=false]", text: /Caminhada longa de 3 km.*sábado, 19\/1/m
      assert_select "[data-done=false]", text: /No dia seguinte, 2 km.*domingo, 20\/1/m
      assert_select "[data-done=false]", text: /2 caminhadas de 40 min.*0 de 2/m
      assert_select "[data-done=false]", text: /1 sessão de escada.*0 de 1/m
    end
  end

  test "a semana pode dizer outro dia para a longa, e o dia seguinte vai junto" do
    change_a2 { it["weeks"].second["long_walk_weekday"] = 3 }

    open_dashboard

    assert_challenge_states "quinta, 17/1", "sexta, 18/1"
  end

  test "com a longa feita na quarta, o dia seguinte é quinta, até a quinta passar" do
    walk_on @user, 4, on: Date.new(2030, 1, 16)
    open_dashboard
    assert_challenge_states "feito", "quinta, 17/1"

    travel_to Date.new(2030, 1, 17).noon
    open_dashboard
    assert_challenge_states "feito", "quinta, 17/1"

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
      assert_select "[data-done=true]", text: /Caminhada longa de 3 km.*feito/m do |rows|
        assert_no_match(/sábado/, rows.first.text)
      end
      assert_select "[data-done=false]", text: /2 caminhadas de 40 min.*1 de 2/m
    end
    assert_select "[data-testid=week]", text: /Faltam três itens para o carimbo da semana\./
  end

  test "faltando um item só, o texto fica no singular" do
    travel_to Date.new(2030, 1, 13).noon
    walk_on @user, 3, on: Date.new(2030, 1, 12)

    open_dashboard

    assert_select "[data-testid=week] header p", text: "7 a 13 de janeiro. Falta um item para o carimbo da semana."
  end

  test "semana completa mostra o carimbo ganho" do
    travel_to Date.new(2030, 1, 13).noon
    2.times { walk_on @user, 1, on: Date.new(2030, 1, 8 + it), minutes: 45 }
    walk_on @user, 3, on: Date.new(2030, 1, 12)

    open_dashboard

    assert_select "[data-testid=week] header p", text: "7 a 13 de janeiro. O carimbo da semana é seu."
    assert_select "[data-week='1'][data-symbol=stamped]", text: /com carimbo/
    assert_select "[data-week='2'][data-symbol=plain]"
  end

  test "avisa quando a longa foi reduzida, e de quanto" do
    change_a2 { it["weeks"].second["challenges"]["long_walk"]["km"] = 19 }
    walk_on @user, 12.5, on: Date.new(2030, 1, 10)

    open_dashboard

    assert_select "[data-testid=challenges] li", text: /Caminhada longa de 14,5 km/ do
      assert_select "small", text: "O plano pede 19 km. Reduzida pela sua mais longa do mês, de 12,5 km."
    end
  end

  test "longa reduzida até o começo do plano não cita a mais longa do mês" do
    change_a2 { it["weeks"].second["challenges"]["long_walk"]["km"] = 19 }

    open_dashboard

    assert_select "[data-testid=challenges] li", text: /Caminhada longa de 10 km/ do
      assert_select "small", text: "O plano pede 19 km. Reduzida para 10 km, o começo do plano."
    end
  end

  test "ensaio que ainda vem: a semana e o dia dele" do
    open_dashboard

    assert_select "section[aria-labelledby=rehearsals-title] h2#rehearsals-title.sr-only", text: "Ensaios"
    assert_select "[data-testid=rehearsals] li", 1
    assert_select "[data-testid=rehearsals] li", text: /Próximo ensaio\s+Semana 3, a partir de 21\/1: 12 km numa caminhada\./
  end

  test "avisa quando o ensaio está acima da longa sugerida" do
    travel_to Date.new(2030, 1, 23).noon

    open_dashboard

    assert_select "[data-testid=rehearsals] li",
      text: /Ensaio desta semana\s+12 km numa caminhada\. O sugerido para você é 3 km\. Ele espera\./
  end

  test "na viagem o ensaio que falta sai da lateral e continua na fila, só com o contorno" do
    travel_to Date.new(2030, 2, 10).noon

    open_dashboard

    assert_select "[data-testid=rehearsals], #rehearsals-title", 0
    assert_select "aside > *", 1   # a placa, sem caixa vazia embaixo
    assert_select "[data-week='3'][data-symbol=rehearsal]", text: /semana de ensaio/
  end

  test "a próxima parada mostra os km de verdade que faltam e a primeira frase da história" do
    walk_on @user, 10, on: Date.new(2030, 1, 8)   # km 5 no mapa: passou do Marco A1

    open_dashboard

    assert_select "[data-testid=next-stop]", text: /Próxima parada\s+Marco A2\s+Faltam 20 km\s+História do marco A2\./
  end

  test "o perfil tem um link para cada cidade no Caminho, a começar pela partida" do
    open_dashboard

    assert_select "[data-testid=profile] svg" do
      assert_equal [ [ "Partida Alfa", map_path(place: "start") ], [ "Marco A1", map_path(place: "a1_mark") ], [ "Marco A2", map_path(place: "a2_mark") ], [ "Marco B2", map_path(place: "b2_mark") ] ],
        css_select("[data-testid=profile] a").map { [ it.text.strip, it["href"] ] }
      assert_select "text", text: "Você está aqui"
      assert_select "text", text: "O treino, até Marco A2"
      assert_select "text", text: "A viagem, de 4 a 5 de fevereiro"
    end
  end

  test "mostra a caminhada no dia certo" do
    walk_on @user, 5.2, on: Date.new(2030, 1, 15), minutes: 58

    open_dashboard

    assert_select "[data-day]", 7
    assert_select "[data-day='2030-01-15']", text: /ter 15.*5,2 km\s+58 min/im
    assert_select "[data-day]", text: /km/, count: 1
  end

  test "duas caminhadas no mesmo dia aparecem as duas, e a sem tempo só com os km" do
    walk_on @user, 3, on: Date.new(2030, 1, 14), minutes: 65
    walk_on @user, 2, on: Date.new(2030, 1, 14)

    open_dashboard

    assert_select "[data-day='2030-01-14'] li", 2
    assert_select "[data-day='2030-01-14'] li", text: /\A\s*3 km\s+1h05\s*\z/
    assert_select "[data-day='2030-01-14'] li", text: "2 km"
  end

  test "hoje fica marcado, e os dias que ainda vêm ficam vazios" do
    open_dashboard

    assert_select "[data-day][aria-current=date]", 1
    assert_select "[data-day='2030-01-16'][aria-current=date]", text: /qua 16, hoje/i
    assert_select "[data-day='2030-01-19']" do |days|
      assert_equal "Sáb 19", days.first.text.squish
    end
  end

  test "fila com um símbolo por semana e o da viagem no fim" do
    travel_to Date.new(2030, 1, 30).noon

    open_dashboard

    assert_select "[data-testid=weeks]" do
      assert_select "h2", text: "As 4 semanas"
      assert_select "[data-week]", 4
      assert_select "[data-week='3'][data-symbol=rehearsal]", text: /Semana 3, 21\/1 a 27\/1, longa de 3 km, semana de ensaio/
      assert_select "[data-week='4'][aria-current=step]", text: /Semana 4, 28\/1 a 3\/2, longa de 3 km, alívio, você está aqui/
      assert_select "[aria-current=step]", 1
      assert_select "li:last-child[data-trip]", text: /Viagem, 4\/2 a 5\/2, 70 km/
    end
  end

  test "a fila diz por escrito quando o ensaio espera e quando foi cumprido" do
    travel_to Date.new(2030, 1, 30).noon
    2.times { walk_on @user, 1, on: Date.new(2030, 1, 21 + it), minutes: 45 }
    walk_on @user, 3, on: Date.new(2030, 1, 26)
    open_dashboard
    assert_select "[data-week='3'][data-symbol=rehearsal_waiting] .sr-only", text: /semana de ensaio, com carimbo, o ensaio espera/

    walk_on @user, 12, on: Date.new(2030, 1, 29)
    open_dashboard
    assert_select "[data-week='3'][data-symbol=rehearsal_done] .sr-only", text: /semana de ensaio, com carimbo, ensaio cumprido/
  end

  test "o ensaio tem na lateral o mesmo símbolo da fila" do
    travel_to Date.new(2030, 1, 26).noon
    walk_on @user, 12, on: Date.new(2030, 1, 26)
    open_dashboard
    assert_rehearsal_symbol "rehearsal_only"

    @user.walks.destroy_all
    2.times { walk_on @user, 1, on: Date.new(2030, 1, 21 + it), minutes: 45 }
    walk_on @user, 3, on: Date.new(2030, 1, 26)
    open_dashboard
    assert_rehearsal_symbol "rehearsal_waiting"
  end

  test "na viagem quem está marcada é a coluna dela" do
    travel_to Date.new(2030, 2, 5).noon

    open_dashboard

    assert_select "[data-trip][aria-current=step]"
    assert_select "[data-week][aria-current=step]", 0
  end

  test "com a rota completa antes do fim da viagem, a coluna dela não fica marcada" do
    travel_whole_world @user
    celebrate_all @user

    open_dashboard

    assert_not World.current.finished?
    assert_select "[data-trip]"
    assert_select "[data-trip][aria-current=step]", 0
  end

  private
    # O painel só abre com as comemorações vistas.
    def open_dashboard
      celebrate_all @user
      get root_url
    end

    # O estado da longa e o do dia seguinte, os dois primeiros da lista.
    def assert_challenge_states(*states)
      assert_equal states, css_select("[data-testid=challenges] .week-item__state").first(2).map { it.text.strip }
    end

    def assert_rehearsal_symbol(symbol)
      assert_select "[data-testid=weeks] [data-week='3'][data-symbol=#{symbol}] .week-symbol--#{symbol.dasherize}"
      assert_select "[data-testid=rehearsals] .week-symbol--#{symbol.dasherize}", text: "3"
    end

    def change_a2
      change_world { |alpha, _| yield alpha["phases"].second }
    end

    # Entrega o YAML das duas regiões para o teste mudar antes de montar o mundo.
    def change_world
      regions = [ world_data("01_alpha"), world_data("02_beta") ]
      yield(*regions)
      World.current = World.new(regions)
    end
end
