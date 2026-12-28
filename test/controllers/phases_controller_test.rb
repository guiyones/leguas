require "test_helper"

class PhasesControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-10"   # semana 1 da Região Alfa, fase A2
    sign_in :viajante
    @user = users(:viajante)
  end

  test "título da página" do
    get phase_url

    assert_select "title", "Fase · Léguas"
  end

  test "comemoração pendente aparece antes da Fase, e o aviso de XP vai junto" do
    travel_to Date.new(2030, 1, 21).noon
    post walks_url, params: { walk: { km: "2", walked_on: Date.current.iso8601 } }
    assert_match(/\A\+/, flash[:notice])

    get phase_url
    assert_redirected_to celebration_url
    follow_redirect!
    assert_select "h1", text: /Um chefe apareceu!/
    assert_select ".flash--notice", text: /\A\+\d+ XP/

    post celebration_url, params: { key: "boss:a2" }
    follow_redirect!
    assert_redirected_to phase_url
    follow_redirect!
    assert_response :success
    assert_select "[data-testid=boss]", text: /Chefe A2/
  end

  test "HUD com nome, nível, título e xp" do
    open_phase

    assert_select "[data-testid=hud]" do
      assert_select "*", text: /Tião/
      assert_select "*", text: /Nível 1/
      assert_select "*", text: /Caminhante/
      assert_select "img[alt=?][src*='art/avatar/portrait']", "Tião"
    end
  end

  test "antes do começo a fase abre na semana 1, com XP 0 e sem bônus do dia" do
    travel_to Date.new(2030, 1, 1).noon
    walk_on @user, 1, 9
    walk_on @user, 0, 9

    open_phase

    assert_response :success
    assert_select "[data-testid=hud]", text: /\b0 XP/
    assert_select "[data-testid=phase]", text: %r{0 / 20 km no mapa}
    assert_select "[data-testid=challenges] [data-done=true]", 0
    assert_select "[data-testid=challenges]", text: %r{Semana 1 de 4 · 7/1 a 13/1 · começa em 7/1}
    assert_select "[data-testid=daily-bonus]", text: "Hoje: 9 km"
  end

  test "depois da última semana a fase abre sem desafios" do
    travel_to Date.new(2030, 2, 10).noon

    open_phase

    assert_response :success
    assert_select "[data-testid=phase]", text: /Fase B1/
    assert_select "[data-testid=challenges]", 0
  end

  test "fase atual em km do mapa e próximo marco em km de verdade" do
    walk_on @user, 0, 24               # km 12 no mapa

    open_phase

    assert_select "[data-testid=phase]" do
      assert_select "*", text: /Fase A2/
      assert_select "*", text: %r{2 / 20 km no mapa}
      assert_select "*", text: /Próximo marco: Marco A2, faltam 6 km/
    end
  end

  test "região sem dicas esconde o painel de dica" do
    travel_to Date.new(2030, 2, 5).noon

    open_phase

    assert_select "[data-testid=phase]", text: /Fase B1/
    assert_select "[data-testid=tip]", 0
  end

  test "fase lendária com o nome em cor de lenda" do
    travel_to Date.new(2030, 2, 6).noon
    climb_on @user, 1, 12              # derruba b1: a fase atual é a B2, lendária

    open_phase

    assert_select "[data-testid=phase] h2.text-legend", text: "Fase B2"
  end

  test "desafios da semana, viajante novo" do
    open_phase

    assert_select "[data-testid=challenges]" do
      assert_select "h2", text: "Desafios da semana"
      assert_select "*", text: "Semana 1 de 4 · 7/1 a 13/1"
      assert_select "[data-done=false]", text: /2 caminhadas de 40 min.*0\/2/m
      assert_select "[data-done=false]", text: /Longa de 3 km/
      assert_select "*", text: "Mochila: Sem carga"
      assert_select "*", text: /Caminhadas curtas:/, count: 0
    end
  end

  test "desafio sem contagem não mostra fração" do
    travel_to Date.new(2030, 1, 15).noon

    open_phase

    assert_select "[data-testid=challenges] [data-done=false]", text: /No dia seguinte, 2 km/ do |rows|
      assert_no_match "/", rows.first.text
    end
  end

  test "progresso parcial não ganha o visto" do
    walk_on @user, 2, 3
    walk_on @user, 1, 2, minutes: 40

    open_phase

    assert_select "[data-testid=challenges] [data-done=false]", text: /2 caminhadas de 40 min.*1\/2/m do |rows|
      assert_no_match "✓", rows.first.text
    end
  end

  test "desafio cumprido com visto e xp, não cumprido com caixa vazia" do
    walk_on @user, 1, 9

    open_phase

    assert_select "[data-testid=challenges] [data-done=true]", text: /Longa de 3 km/ do
      assert_select "*", text: /✓/
      assert_select ".sr-only", text: "feito"
      assert_select "*", text: /\+30 XP/
    end
    assert_select "[data-testid=challenges] [data-done=false]", text: /2 caminhadas/ do
      assert_select "*", text: /☐/
      assert_select ".sr-only", text: "a fazer"
      assert_select "*", text: /\+30 XP/
      assert_select ".text-ember, .alert", 0
    end
  end

  test "sem a missão do dia" do
    open_phase

    assert_select "[data-testid=mission]", 0
    assert_no_match(/Missão/, response.body)
  end

  test "bônus do dia sem caminhada" do
    open_phase

    assert_select "[data-testid=daily-bonus].caption", text: "Hoje: 0 km · bônus do dia em 3 km"
  end

  test "bônus do dia com a meta congelada" do
    @user.walks.create!(km: 3.55, walked_on: Date.current)
    @user.missions.update_all(goal_km: 5)

    open_phase

    assert_select "[data-testid=daily-bonus]", text: "Hoje: 3,55 km · bônus do dia em 5 km"
  end

  test "bônus do dia cumprido" do
    @user.walks.create!(km: 3, walked_on: Date.current)

    open_phase

    assert_select "[data-testid=daily-bonus].text-gold", text: "Hoje: 3 km · ✓ bônus do dia +20 XP"
  end

  test "chefe esperando não tira os desafios da semana" do
    travel_to Date.new(2030, 1, 23).noon

    open_phase

    assert_select "[data-testid=boss]", text: /Chefe A2/
    assert_select "[data-testid=challenges]", text: /Semana 3 de 4/
  end

  test "chefe esperando sem semana mostra o painel dele, sem cobrança" do
    travel_to Date.new(2030, 2, 5).noon

    open_phase

    assert_select "[data-testid=challenges]", 0
    assert_select "[data-testid=boss]", text: /Chefe B1/
    assert_select "[data-testid=boss]", text: /Ele espera o tempo que for preciso/
    assert_select "[data-testid=boss] img[alt=?][src*='art/bosses/b1']", "Chefe B1"
    assert_no_match(/atras|perdeu|falhou|prazo|guardados|sugerida/i, response.body)
  end

  test "chefe escondido: a semana e o dia em que ele aparece, sem o nome" do
    open_phase

    assert_select "[data-testid=challenges]"
    assert_select "[data-testid=boss]", text: "O chefe desta fase aparece na semana 3, em 21/1"
    assert_no_match "Chefe A2", response.body
  end

  test "chefe esperando com a longa ainda abaixo do feito" do
    travel_to Date.new(2030, 1, 23).noon

    open_phase

    assert_select "[data-testid=boss]", text: /Chefe A2/
    assert_select "[data-testid=boss]", text: /O chefe pede uma caminhada de 12 km; o sugerido para esta semana é 3 km\. Ele espera\./
    assert_no_match(/atras|perdeu|falhou|prazo/i, response.body)
  end

  test "chefe esperando na semana de alívio fala do sugerido da semana" do
    change_a2 { it["weeks"].fourth["challenges"]["long_walk"]["km"] = 10 }
    walk_on @user, 11, on: Date.new(2030, 1, 22)
    travel_to Date.new(2030, 1, 29).noon

    open_phase

    assert_select "[data-testid=challenges]", text: /alívio/
    assert_select "[data-testid=boss]", text: /O chefe pede uma caminhada de 12 km; o sugerido para esta semana é 10 km\. Ele espera\./
    assert_no_match(/ainda é/, response.body)
  end

  test "chefe de dois dias em semana com dia seguinte soma os dois" do
    change_a2 do |phase|
      phase["boss"] = { "name" => "Dupla", "description" => "x", "kind" => "consecutive_days", "days" => 2, "km" => 24, "load_kg" => 0, "week" => 3 }
      phase["weeks"].third["challenges"].merge!("long_walk" => { "km" => 14 }, "next_day_walk" => { "km" => 7 })
    end
    walk_on @user, 13, on: Date.new(2030, 1, 15)
    travel_to Date.new(2030, 1, 23).noon

    open_phase

    assert_select "[data-testid=boss]", text: /O chefe pede 24 km em 2 dias seguidos; o sugerido para esta semana é 21 km, somando os dois dias\. Ele espera\./
  end

  test "chefe de dois dias em semana sem dia seguinte mostra só a longa" do
    change_a2 do |phase|
      phase["boss"] = { "name" => "Dupla", "description" => "x", "kind" => "consecutive_days", "days" => 2, "km" => 24, "load_kg" => 0, "week" => 3 }
      phase["weeks"].third["challenges"]["long_walk"]["km"] = 16
    end
    walk_on @user, 10, on: Date.new(2030, 1, 15)
    travel_to Date.new(2030, 1, 23).noon

    open_phase

    assert_select "[data-testid=boss]", text: /O chefe pede 24 km em 2 dias seguidos; o sugerido para esta semana é 11,5 km\. Ele espera\./
  end

  test "chefe esperando com a longa no alcance, sem aviso" do
    change_a2 { it["weeks"].third["challenges"]["long_walk"]["km"] = 12 }
    walk_on @user, 11, on: Date.new(2030, 1, 15)
    travel_to Date.new(2030, 1, 23).noon

    open_phase

    assert_select "[data-testid=boss]", text: /Chefe A2.*Ele espera o tempo que for preciso/m
    assert_no_match "O chefe pede", response.body
  end

  test "chefe vencido mostra o dia em que caiu" do
    walk_on @user, 12, on: Date.new(2030, 1, 22)
    travel_to Date.new(2030, 1, 24).noon

    open_phase

    assert_select "[data-testid=challenges]"
    assert_select "[data-testid=boss]", text: "Chefe vencido em 22/1"
  end

  test "chefe que ficou para trás continua à espera, uma linha por fase" do
    travel_to Date.new(2030, 2, 6).noon
    climb_on @user, 1, 12              # derruba b1: a fase atual é a B2, já em outra região

    open_phase

    assert_select "[data-testid=phase]", text: /Fase B2/
    assert_select "[data-testid=boss]", text: /Chefe B2/
    assert_select "[data-testid=waiting-boss]", 1
    assert_select "[data-testid=waiting-boss]", text: "Ainda à sua espera: Chefe A2. x"
    assert_no_match(/atras|perdeu|falhou|prazo/i, response.body)
  end

  test "chefe da fase atual não repete na linha dos que ficaram para trás" do
    travel_to Date.new(2030, 1, 23).noon

    open_phase

    assert_select "[data-testid=boss]", text: /Chefe A2/
    assert_select "[data-testid=waiting-boss]", 0
  end

  test "fase sem chefe não fala em chefe" do
    change_a2 { it.delete("boss") }

    open_phase

    assert_select "[data-testid=challenges]"
    assert_select "[data-testid=boss]", 0
    assert_no_match(/chefe/i, css_select("main").text)
  end

  test "longa segurada pela mais longa do mês mostra a do plano" do
    change_a2 do
      it["weeks"].first["challenges"]["long_walk"]["km"] = 19
      it["weeks"].first["challenges"]["next_day_walk"] = { "km" => 10 }
    end
    walk_on @user, 12.5, on: Date.new(2030, 1, 5)

    open_phase

    assert_select "[data-testid=challenges]" do
      assert_select "[data-done=false]", text: /Longa de 14,5 km/
      assert_select ".caption", text: "plano: 19 km; sugerida pela sua mais longa do mês"
      assert_select "[data-done=false]", text: /No dia seguinte, 7,5 km/
    end
  end

  test "longa segurada no piso diz que é o começo do plano" do
    change_a2 { it["weeks"].first["challenges"]["long_walk"]["km"] = 11 }

    open_phase

    assert_select "[data-testid=challenges]" do
      assert_select "[data-done=false]", text: /Longa de 10 km/
      assert_select ".caption", text: "plano: 11 km; sugerida: 10 km, o começo do plano"
      assert_select "*", text: /mais longa do mês/, count: 0
    end
  end

  test "longa do plano não fala em sugerida" do
    open_phase

    assert_no_match(/plano:|sugerida/, css_select("[data-testid=challenges]").text)
  end

  test "lembrete da semana" do
    travel_to Date.new(2030, 1, 15).noon

    open_phase

    assert_select "[data-testid=challenges]", text: /Mochila: Sem carga.*Lembrete 2/m
  end

  test "botão grande de registrar" do
    open_phase

    assert_select "a[href=?]", new_walk_path, text: "Registrar caminhada"
  end

  test "sem escada na semana não mostra o registro de escada" do
    change_a2 { it["weeks"].first["stairs"] = "não" }

    open_phase

    assert_select "[data-testid=challenges]"
    assert_select "a[href=?]", new_stair_session_path, count: 0
  end

  test "botão de registrar escada na semana com escada" do
    open_phase

    assert_select "a.btn-game--secondary[href=?]", new_stair_session_path, text: "Registrar escada"
  end

  test "com o km completo o viajante fica no fim da fase" do
    walk_on @user, 1, 80

    open_phase

    assert_select "[data-testid=phase]" do
      assert_select "*", text: /Fase A2/
      assert_select "*", text: %r{20 / 20 km no mapa}
      assert_select "*", text: /Próximo marco/, count: 0
    end
  end

  test "fim do mundo conhecido, sem semana e com o chefe vencido" do
    travel_whole_world @user

    open_phase

    assert_select "[data-testid=phase]", text: /fim do mundo conhecido/
    assert_select "[data-testid=challenges]", 0
    assert_select "[data-testid=boss]", text: /Chefe vencido em/
  end

  test "fim do mundo conhecido na chegada, com o chefe ainda esperando" do
    travel_to Date.new(2030, 2, 10).noon
    walk_on @user, 1, 70

    open_phase

    assert_select "[data-testid=phase]", text: /fim do mundo conhecido/
    assert_select "[data-testid=boss]", text: /Ele espera o tempo que for preciso/
  end

  test "desafios seguem a semana da data, não os km andados" do
    walk_on @user, 1, 40
    travel_to Date.new(2030, 1, 15).noon

    open_phase

    assert_select "[data-testid=challenges]", text: /Semana 2 de 4/
  end

  test "semana leve" do
    travel_to Date.new(2030, 1, 29).noon

    open_phase

    assert_select "[data-testid=challenges]", text: %r{Semana 4 de 4 · 28/1 a 3/2 · alívio}
  end

  test "foco da fase perto do nome" do
    open_phase

    assert_select "[data-testid=phase]", text: /Foco A2/
    assert_no_match(/Chefão:/, response.body)
  end

  test "desnível acumulado no total" do
    walk_on @user, 1, 5
    climb_on @user, 1, 100

    open_phase

    assert_select "[data-testid=phase]", text: /m subidos/
  end

  test "sem dica do plano, pra o botão de registrar caber sem rolar" do
    open_phase

    assert_select "[data-testid=tip]", 0
    assert_no_match "Dica do plano", response.body
  end

  test "barra com Painel, Fase, Mapa, Diário e Menu" do
    open_phase

    assert_select "nav[aria-label=?]", "Navegação principal" do
      assert_select "li:first-child a[href=?]", root_path, text: "Painel"
      assert_select "a[href=?]", phase_path
      assert_select "a[href=?]", map_path
      assert_select "a[href=?]", menu_path, text: "Menu"
      assert_select "a[href=?]", journal_path, text: "Diário"
      assert_select "a", text: "Registrar", count: 0
    end
  end

  test "cena da fase com viajante na posição" do
    walk_on @user, 1, 40               # km 20 no mapa: metade da A2

    open_phase

    assert_select "[data-testid=scene][aria-label=?]", "Mapa da fase: 10 de 20 km no mapa"
    assert_select "[data-testid=scene] [data-traveler][data-fraction=?]", "0.5"
  end

  test "zero km: viajante no começo" do
    open_phase

    assert_select "[data-testid=scene] [data-traveler][data-fraction=?]", "0.0"
  end

  test "marco da cena sempre com o nome e o km; alcançado ganha o ponto dourado" do
    open_phase
    assert_select "[data-landmark=a2_mark][data-reached=false]", text: /Marco A2\s*km 5/ do
      assert_select ".phase-scene__name", text: "Marco A2"
    end
    assert_select ".phase-scene__mark--reached", 0

    walk_on @user, 1, 30
    open_phase
    assert_select "[data-landmark=a2_mark][data-reached=true]", text: /Marco A2\s*km 5/ do
      assert_select ".phase-scene__name", text: "Marco A2"
    end
    assert_select ".phase-scene__mark--reached", 1
  end

  test "a cidade do fim da fase aparece na cena, e o chefe não" do
    change_a2 { it["landmarks"] << { "key" => "a2_end", "name" => "Fim A2", "at_km" => 20, "story" => "x" } }
    travel_to Date.new(2030, 1, 21).noon

    open_phase

    assert_select "[data-testid=scene]" do
      assert_select "[data-landmark]", 2
      assert_select "[data-landmark=a2_end][data-reached=false]", text: /Fim A2\s*km 20/
      assert_select "text", text: /Chefe/, count: 0
      assert_select "[data-scene-boss]", 0
    end
    assert_no_match(/#\h{6}/, css_select("[data-testid=scene]").to_s)
  end

  private
    # A Fase só abre com as comemorações vistas.
    def open_phase
      celebrate_all @user
      get phase_url
    end

    def change_a2
      data = world_data("01_alpha")
      yield data["phases"].second
      World.current = World.new([ data ])
    end
end
