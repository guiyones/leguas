require "test_helper"

class WalksControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-10"
    sign_in :viajante
  end

  test "formulário vem com a data de hoje" do
    get new_walk_url

    assert_response :success
    assert_select "input[name='walk[walked_on]'][value=?]", Date.current.iso8601
    assert_select "input[name='walk[km]'][inputmode=decimal]"
    assert_select "input[name='walk[duration]']", 0
    assert_select "input[name='walk[duration_hours]'][inputmode=numeric]"
    assert_select "input[name='walk[duration_minutes]'][inputmode=numeric]"
    assert_select "input[name='walk[duration_seconds]'][inputmode=numeric]"
    assert_select ".duration-field__unit", %w[h min s].size
  end

  test "registrar avisa e volta à Semana" do
    assert_difference -> { users(:viajante).walks.count }, 1 do
      post walks_url, params: { walk: { km: "2", walked_on: Date.current.iso8601 } }
    end

    assert_redirected_to root_url
    assert_equal "Caminhada registrada.", flash[:notice]
  end

  test "caminhada de antes do começo do jogo entra no histórico com o mesmo aviso" do
    travel_to Date.new(2030, 1, 5).noon

    post walks_url, params: { walk: { km: "5", walked_on: Date.current.iso8601 } }

    assert_redirected_to root_url
    assert_equal "Caminhada registrada.", flash[:notice]
    assert_equal 1, users(:viajante).walks.count
  end

  test "vencer um marco leva pra celebração" do
    walk_on users(:viajante), 1, 5
    post walks_url, params: { walk: { km: "3", walked_on: Date.current.iso8601 } }   # 8 km, 4 no mapa: Marco A1

    assert_redirected_to celebration_url
    assert_equal "Caminhada registrada.", flash[:notice]
  end

  test "caminhada inválida volta com erro" do
    post walks_url, params: { walk: { km: "0", walked_on: Date.current.iso8601 } }

    assert_response :unprocessable_entity
    assert_select ".field-error"
  end

  test "editar caminhada de 10 dias atrás não bloqueia o campo de data" do
    walk = users(:viajante).walks.create!(km: 3, walked_on: Date.current)

    travel 10.days do
      get edit_walk_url(walk)

      assert_response :success
      assert_select "input[name='walk[walked_on]'][min=?]", walk.walked_on.iso8601
    end
  end

  test "a lista mostra, edita e exclui" do
    walk = users(:viajante).walks.create!(km: 1, walked_on: Date.current, note: "Parque")

    get walks_url
    assert_select "li", text: /Parque/

    patch walk_url(walk), params: { walk: { km: "2" } }
    assert_redirected_to walks_url
    assert_equal 2, walk.reload.km

    delete walk_url(walk)
    assert_redirected_to walks_url
    assert_not Walk.exists?(walk.id)
  end

  test "a de fora da peregrinação volta às Outras caminhadas, editada ou excluída" do
    walk = walk_on(users(:viajante), 5, on: Date.new(2030, 1, 6))

    patch walk_url(walk), params: { walk: { note: "Parque" } }
    assert_redirected_to walks_url(others: 1)

    delete walk_url(walk)
    assert_redirected_to walks_url(others: 1)
  end

  test "a que muda de data volta à lista em que passa a ficar" do
    walk = walk_on(users(:viajante), 5, on: Date.new(2030, 1, 6))

    patch walk_url(walk), params: { walk: { walked_on: "2030-01-07" } }
    assert_redirected_to walks_url

    patch walk_url(walk), params: { walk: { walked_on: "2030-01-06" } }
    assert_redirected_to walks_url(others: 1)
  end

  test "caminhada com mochila" do
    post walks_url, params: { walk: { km: "2", walked_on: Date.current.iso8601, load_kg: "5" } }

    assert_equal 5, users(:viajante).walks.last.load_kg
  end

  test "novo tem link pra escada" do
    get new_walk_url

    assert_select "a[href=?]", new_stair_session_path, text: /Registrar escada/
  end

  test "caminhadas e escadas na mesma lista, cada uma com os seus links" do
    walk = users(:viajante).walks.create!(km: 1, walked_on: Date.current - 1, note: "Parque")
    stair = users(:viajante).stair_sessions.create!(climbs: 3, climbed_on: Date.current, note: "Prédio", load_kg: "2,5")

    get walks_url

    assert_equal [ "qui, 10/1", "qua, 9/1" ], css_select(".walk__day").map(&:text)
    assert_select ".walk:first-child" do
      assert_select "strong", text: "3 subidas"
      assert_equal [ "26 m de subida", "2,5 kg na mochila" ], css_select(".walk:first-child .walk__fact").map { it.text.squish }.compact_blank
      assert_select ".walk__notes", text: "Prédio"
      assert_no_match(/km/, css_select(".walk:first-child").text)
      assert_select "a[href=?][aria-label=?]", edit_stair_session_path(stair), "Editar a escada de qui, 10/1", text: "Editar"
      assert_select "form[action=?][data-turbo-confirm^='Excluir essa subida de escada'] button[aria-label=?]", stair_session_path(stair), "Excluir a escada de qui, 10/1", text: "Excluir"
    end
    assert_select ".walk:last-child" do
      assert_select "a[href=?][aria-label=?]", edit_walk_path(walk), "Editar a caminhada de 1 km de qua, 9/1", text: "Editar"
      assert_select "form[action=?][data-turbo-confirm^='Excluir essa caminhada'] button", walk_path(walk), text: "Excluir"
    end
  end

  test "a lista diz o papel de cada caminhada na semana, com a longa em destaque" do
    walk_on users(:viajante), 3, 3, minutes: 40
    walk_on users(:viajante), 2, 2, minutes: 40

    get walks_url

    assert_equal [ "Caminhada de 40 min", "Longa da semana" ], css_select(".walk__feats").map { it.text.squish }
    assert_equal [ "3 km" ], css_select(".walk--long .walk__km").map(&:text)
  end

  test "sem tempo, subida, traçado nem mochila a linha aparece sem os campos" do
    walk_on users(:viajante), 1, 2
    users(:viajante).walks.create!(km: 2, walked_on: Date.current, elevation_gain_m: 0)

    get walks_url

    assert_equal [ "2 km", "2 km" ], css_select(".walk__km").map(&:text)
    assert_equal [ "" ], css_select(".walk__fact").map { it.text.squish }.uniq
    assert_select ".walk svg, .walk__notes, .walk a[target=_blank]", 0
  end

  test "sem nada registrado diz isso, e os totais só têm o que existe" do
    get walks_url

    assert_select "p", text: "Nenhuma caminhada ainda."
    assert_equal [ "Caminhadas 0" ], css_select("[data-testid=totals] dl div").map { it.text.squish }
    assert_no_match "Outras caminhadas", response.body
  end

  test "antes do começo diz quando as caminhadas passam a contar, e as de agora ficam nas outras" do
    travel_to Date.new(2030, 1, 5).noon
    walk = walk_on(users(:viajante), 1, 5, minutes: 60)

    get walks_url
    assert_select "p", text: "As caminhadas começam a contar em 7 de janeiro."
    assert_select ".walk", 0
    assert_select "[data-testid=others] a[href=?]", walks_path(others: 1), text: "Antes de 7 de janeiro"

    get walks_url(others: 1)
    assert_select "title", "Outras caminhadas · Rumo"
    assert_select "h1", text: "Outras caminhadas"
    assert_select "a[href=?]", walks_path, text: "Voltar a Caminhadas"
    assert_equal [ "sex, 4/1/2030" ], css_select(".walk__day").map(&:text)
    assert_select ".walk a[href=?]", edit_walk_path(walk)
    assert_equal [ "" ], css_select(".walk__feats").map { it.text.squish }
    assert_select "[data-week], .week-symbol", 0
  end

  test "mudar ou remover a caminhada volta à lista dela: a de agora, a da terminada ou as outras" do
    play_two_test_worlds on: "2030-04-20"

    { "2030-04-16" => walks_url, "2030-03-30" => walks_url(pilgrimage: "world"), "2030-04-08" => walks_url(others: 1) }.each do |date, list_url|
      walk = walk_on(users(:viajante), 1, on: Date.parse(date))
      celebrate_all users(:viajante)

      patch walk_url(walk), params: { walk: { note: "Com chuva" } }
      assert_redirected_to list_url, date

      delete walk_url(walk)
      assert_redirected_to list_url, date
    end
  end

  test "sem outra em curso, a caminhada da terminada volta a Caminhadas" do
    travel_to Date.new(2030, 4, 2).noon
    walk = walk_on(users(:viajante), 1, on: Date.new(2030, 3, 31))

    delete walk_url(walk)

    assert_redirected_to walks_url
  end

  test "com outra em curso, as caminhadas da terminada ficam numa lista só dela, com os totais e a volta" do
    play_two_test_worlds on: "2030-04-20"
    walk_on users(:viajante), 12, on: Date.new(2030, 1, 22), minutes: 150
    walk_on users(:viajante), 40, on: Date.new(2030, 2, 5)
    walk_on users(:viajante), 7, on: Date.new(2030, 4, 16)

    get walks_url(pilgrimage: "world")

    assert_response :success
    assert_select "title", "Caminhadas do Caminho Alfa, 2030 · Rumo"
    assert_select "h1", text: "Caminhadas do Caminho Alfa, 2030"
    assert_select "nav a[aria-current=true]", text: "Caminhadas"
    assert_equal [ "ter, 5/2", "ter, 22/1" ], css_select(".walk__day").map(&:text)
    assert_equal [ "Carimbo de Marco B2", "Longa da semana Chefe A2 Carimbo de Marco A1" ], css_select(".walk__feats").map { it.text.squish }
    assert_equal [ "No Caminho Alfa", "52 km", "12 de 60 km de treino", "40 de 70 km de viagem" ], css_select("[data-testid=totals] p").map(&:text)
    assert_select "main a[href=?]", walks_path, text: "Voltar a Caminhadas"
    assert_select "[data-testid=others], [data-testid=strava], [data-testid=account], main a[href=?]", new_walk_path, 0

    get walks_url
    assert_equal [ "ter, 16/4" ], css_select(".walk__day").map(&:text)
    assert_select "main a", text: "Voltar a Caminhadas", count: 0
  end

  test "a lista da terminada sem caminhadas diz isso, sem esperar mais nenhuma" do
    play_two_test_worlds on: "2030-04-20"

    get walks_url(pilgrimage: "world")

    assert_select "p", text: "Nenhuma caminhada nesta peregrinação."
  end

  test "sem outra em curso, a lista da terminada é a própria Caminhadas" do
    travel_to Date.new(2030, 4, 2).noon
    walk_on users(:viajante), 5, on: Date.new(2030, 1, 9)
    walk_on users(:viajante), 6, on: Date.new(2030, 4, 1)

    [ walks_url, walks_url(pilgrimage: "world") ].each do |url|
      get url

      assert_select "h1", text: "Caminhadas"
      assert_equal [ "qua, 9/1" ], css_select(".walk__day").map(&:text)
      assert_select "[data-testid=others] a", text: "Fora da peregrinação"
      assert_select "a[href=?]", new_walk_path, text: "Registrar caminhada"
      assert_select "main a", text: "Voltar a Caminhadas", count: 0
    end
  end

  test "peregrinação desconhecida volta a Caminhadas" do
    [ { pilgrimage: "xyz" }, { pilgrimage: "" }, { pilgrimage: [ "world" ] }, { pilgrimage: { a: "b" } } ].each do |params|
      get walks_url(params)

      assert_redirected_to walks_url
    end
  end

  test "as outras, sem nenhuma, dizem isso" do
    get walks_url(others: 1)

    assert_response :success
    assert_select "p", text: "Nenhuma caminhada fora da peregrinação."
  end

  test "a escada sozinha também fica na semana dela, com 0 km" do
    climb_on users(:viajante), 0, 5

    get walks_url

    assert_select "[data-week='1'] .walk-group__km", text: "0 km"
    assert_select "p", text: "Nenhuma caminhada ainda.", count: 0
  end

  test "o Strava desconectado oferece conectar" do
    get walks_url

    assert_select "[data-testid=strava]" do
      assert_select "a[href=?]", new_strava_connection_path, text: "Conectar com Strava"
      assert_select "button, input", 0
    end
  end

  test "o Strava conectado diz a última busca e desconecta" do
    connection = users(:viajante).create_strava_connection!(athlete_id: 1, access_token: "t", refresh_token: "r",
      expires_at: 1.hour.from_now, scopes: "read,activity:read_all,activity:write")

    get walks_url
    assert_select "[data-testid=strava] p", text: "Conectado. Nenhuma busca ainda."

    connection.update!(synced_at: 20.minutes.ago)
    get walks_url
    assert_select "[data-testid=strava]" do
      assert_select "p", text: "Conectado. Última busca hoje, às 11h40."
      assert_select "input[type=checkbox], label", 0
      assert_select "form[data-turbo-confirm='Desconectar o Strava? As caminhadas que já vieram ficam.'] button", text: "Desconectar"
      assert_select "a", 0
    end
  end

  test "a conta mostra o nome, o campo fechado para mudar, e sair" do
    get walks_url

    assert_select "[data-testid=account]" do
      assert_select "p", text: "Tião"
      assert_select "details:not([open]) summary", text: "Mudar o nome"
      assert_select "form[action=?] input[name='user[name]'][value='Tião']:not([autofocus])", profile_path
      assert_select "[aria-invalid], [aria-describedby], #user_name_error", 0
      assert_select "form[action=?] button", session_path, text: "Sair"
    end
  end

  test "Registrar e Rotas salvas ficam ao lado do título" do
    get walks_url

    { "Registrar caminhada" => new_walk_path, "Registrar escada" => new_stair_session_path, "Rotas salvas" => routes_path }.each do |name, path|
      assert_select ".walks__header a[href=?]", path, text: name
    end
  end

  test "não mexe na caminhada de outro viajante" do
    other = users(:novato).walks.create!(km: 1, walked_on: Date.current)

    patch walk_url(other), params: { walk: { km: "9" } }

    assert_response :not_found
  end

  test "registrar guarda tempo, passos e subida e a lista mostra" do
    post walks_url, params: { walk: { km: "3,55", walked_on: Date.current.iso8601, duration_hours: "", duration_minutes: "38", duration_seconds: "51", steps: "4.507", elevation_gain_m: 32 } }

    walk = users(:viajante).walks.order(:id).last
    assert_equal [ 2331, 4507, 32 ], [ walk.duration_s, walk.steps, walk.elevation_gain_m ]

    get walks_url
    assert_equal [ "38 min 10:57 por km", "32 m de subida", "" ], css_select(".walk__fact").map { it.text.squish }
    assert_select ".walk__notes", text: "4.507 passos"
  end

  test "formulário sem rotas não mostra o select, mas convida a salvar uma" do
    get new_walk_url

    assert_select "select[name='walk[route_id]']", count: 0
    assert_select "a[href=?]", new_route_path, text: "Salvar um caminho novo como rota"
  end

  test "formulário com rotas mostra o select com km em cada opção" do
    route = users(:viajante).routes.create!(name: "Volta do Guanabara", km: "3,55")
    users(:novato).routes.create!(name: "Alheia", km: 2)

    get new_walk_url

    assert_select "label", text: "Rota"
    assert_select "select[name='walk[route_id]'] option", count: 2
    assert_select "select[name='walk[route_id]'] option[value=?][data-km=?]", route.id.to_s, "3.55", text: "Volta do Guanabara (3,55 km)"
    assert_select "a[href=?]", new_route_path, text: "Salvar um caminho novo como rota"
  end

  test "rota com tempo leva o tempo na opção, sem tempo não" do
    timed = users(:viajante).routes.create!(name: "Volta longa", km: 8, duration_s: 5480)
    untimed = users(:viajante).routes.create!(name: "Volta curta", km: 2)

    get new_walk_url

    assert_select "option[value=?][data-duration-s=?]", timed.id.to_s, "5480"
    assert_select "option[value=?][data-duration-s]", untimed.id.to_s, 0
  end

  test "registrar com rota grava a rota" do
    route = users(:viajante).routes.create!(name: "Volta", km: 3.55)

    post walks_url, params: { walk: { km: "3,55", walked_on: Date.current.iso8601, route_id: route.id } }

    assert_equal route, users(:viajante).walks.order(:id).last.route
  end

  test "rota de outro usuário não vale" do
    route = users(:novato).routes.create!(name: "Alheia", km: 2)

    assert_no_difference -> { Walk.count } do
      post walks_url, params: { walk: { km: 2, walked_on: Date.current.iso8601, route_id: route.id } }
    end

    assert_response :unprocessable_entity
  end

  test "o traçado da caminhada do Strava leva a ela" do
    walk = strava_walk

    get walks_url

    assert_select ".walk a[href=?][target=_blank][rel=noopener]", "https://www.strava.com/activities/#{walk.strava_activity_id}" do
      assert_select "svg.walk-trace[aria-hidden=true]"
      assert_select ".sr-only", text: "Ver no Strava"
    end
  end

  test "sem traçado, a do Strava tem o link escrito" do
    walk = strava_walk
    walk.update!(trace: nil)

    get walks_url

    assert_select ".walk a[href=?]", "https://www.strava.com/activities/#{walk.strava_activity_id}", text: "Ver no Strava"
    assert_select ".walk a .sr-only, .walk svg", 0
  end

  test "editar caminhada do Strava trava km, data e tempo" do
    get edit_walk_url(strava_walk)

    %w[ km walked_on duration_hours duration_minutes duration_seconds ].each do |field|
      assert_select "input[name='walk[#{field}]'][readonly]"
    end
    assert_match "vem do Strava", response.body
    assert_select "button", text: "Não é esta caminhada", count: 0
  end

  test "editar caminhada manual não trava nada" do
    get edit_walk_url(users(:viajante).walks.create!(km: 2, walked_on: Date.current))

    assert_select "input[readonly]", 0
    assert_select "button", text: "Não é esta caminhada", count: 0
  end

  test "atualizar caminhada do Strava não muda km nem data, mas muda a mochila" do
    walk = strava_walk

    patch walk_url(walk), params: { walk: { km: "9", walked_on: (Date.current - 1).iso8601, duration_minutes: "5", load_kg: "5" } }

    walk.reload
    assert_equal 4, walk.km
    assert_equal Date.current, walk.walked_on
    assert_equal 2331, walk.duration_s
    assert_equal 5, walk.load_kg
  end

  test "registrar com Strava conectado mostra a dica" do
    users(:viajante).create_strava_connection!(athlete_id: 1, access_token: "tok", refresh_token: "ref",
                                               expires_at: 1.hour.from_now, scopes: "read,activity:read_all,activity:write")

    get new_walk_url

    assert_match "Caminhou com o relógio? Ela vem sozinha do Strava.", response.body
  end

  test "registrar sem Strava não mostra a dica" do
    get new_walk_url

    assert_no_match "Caminhou com o relógio?", response.body
  end

  private
    def strava_walk
      users(:viajante).walks.create!(km: 4, walked_on: Date.current, duration_s: 2331, strava_activity_id: 5,
                                     trace: [ [ 0, 0 ], [ 0.5, 1 ], [ 1, 0.2 ] ])
    end
end
