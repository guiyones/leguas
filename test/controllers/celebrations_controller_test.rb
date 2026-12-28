require "test_helper"

class CelebrationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-22"   # semana 3: o chefe A2 já apareceu
    sign_in :viajante
    @user = users(:viajante)
  end

  test "sem pendência volta pro início" do
    travel_to Date.new(2030, 1, 10).noon

    get celebration_url

    assert_redirected_to phase_url
  end

  test "comemoração aberta pelo painel volta ao painel, e a aberta pela Fase volta à Fase" do
    get root_url
    assert_redirected_to celebration_url
    celebrate_all @user
    get celebration_url
    assert_redirected_to root_url

    @user.celebrations.destroy_all
    get phase_url
    assert_redirected_to celebration_url
    celebrate_all @user
    get celebration_url
    assert_redirected_to phase_url
  end

  test "depois de salvar uma caminhada a comemoração leva à Fase, mesmo com um painel aberto antes" do
    get root_url
    assert_redirected_to celebration_url

    post walks_url, params: { walk: { km: "2", walked_on: Date.current.iso8601 } }
    assert_redirected_to celebration_url
    celebrate_all @user

    get celebration_url
    assert_redirected_to phase_url
  end

  test "sequência: carimbo e depois início" do
    walk_on @user, 1, 4
    celebrate_all @user
    post walks_url, params: { walk: { km: "4", walked_on: Date.current.iso8601 } }   # 8 km: o 4 do mapa

    get celebration_url
    assert_select "h1", text: /Carimbo conquistado/
    assert_select "*", text: /Marco A1/
    assert_select "img[alt=?][src*='art/stamps/a1_mark']", "Carimbo Marco A1"
    assert_select "button", text: "Continuar"
    post celebration_url, params: { key: "landmark:a1_mark" }
    assert_redirected_to celebration_url

    get celebration_url
    assert_redirected_to phase_url
  end

  test "fase vencida mostra a insígnia" do
    walk_on @user, 0, 12   # derruba o Chefe A2
    celebrate_all @user, except: "phase:a2"

    get celebration_url

    assert_select "h1", text: /Chefe derrotado!/
    assert_select "*", text: /Fase A2/
    assert_select "*", text: /Insígnia A2/
    assert_select "img[alt=?][src*='art/insignias/a2']", "Insígnia Fase A2"
  end

  test "título novo mostra o retrato" do
    walk_on @user, 1, 80
    celebrate_all @user, except: "title:andarilho"

    get celebration_url

    assert_select "h1", text: /Novo título!/
    assert_select "img[alt=?][src*='art/avatar/portrait']", "Tião"
  end

  test "chefe apareceu, sem nenhuma caminhada" do
    get celebration_url

    assert_select "h1", text: /Um chefe apareceu!/
    assert_select "h2", text: "Chefe A2"
    assert_select "*", text: /Ele espera o tempo que for preciso/
    assert_select "img[alt=?][src*='art/bosses/a2']", "Chefe A2"
    assert_select "button", text: "Aceitar o desafio"
    assert_select "button", text: "Continuar", count: 0
    post celebration_url, params: { key: "boss:a2" }
    get celebration_url
    assert_redirected_to phase_url
  end

  test "região completa apresenta a próxima" do
    walk_on @user, 1, 60
    walk_on @user, 0, 12
    celebrate_all @user, except: "region:alpha"

    get celebration_url

    assert_select "h1", text: /NÍVEL COMPLETO/
    assert_select "h2", text: "Região Alfa"
    assert_select "*", text: /A próxima região te espera: Região Beta/
  end

  test "região completa conta os km e o XP de verdade, não os do mapa" do
    walk_on @user, 5, on: Date.new(2030, 1, 2)    # antes do começo do jogo
    walk_on @user, 1, 60
    walk_on @user, 0, 12
    celebrate_all @user, except: "region:alpha"

    get celebration_url

    assert_select "dd", text: "72 km"             # 30 km no mapa
    assert_select "dd", text: "1620"              # 720 dos km + 900 dos marcos, fases e região
  end

  test "região completa com o chefe esperando mostra só as insígnias ganhas e não conta o XP da fase dele" do
    walk_on @user, 60, on: Date.new(2030, 1, 10)   # antes de o chefe aparecer
    celebrate_all @user, except: "region:alpha"

    get celebration_url

    assert_select "h1", text: /NÍVEL COMPLETO/
    assert_select "img[src*='art/insignias/a1']", 1
    assert_select "img[src*='art/insignias/a2']", 0
    assert_select "dd", text: "1250"              # 600 dos km + 50 dos marcos + 100 da A1 + 500 da região
  end

  test "região completa não diz que a próxima espera quando ela já começou" do
    walk_on @user, 60, on: Date.new(2030, 1, 10)
    travel_to Date.new(2030, 2, 5).noon
    celebrate_all @user, except: "region:alpha"

    get celebration_url

    assert_select "h1", text: /NÍVEL COMPLETO/
    assert_select "*", text: /te espera|fim do mundo conhecido/, count: 0
  end

  test "última região completa é o fim do mundo conhecido" do
    travel_whole_world @user
    celebrate_all @user, except: "region:beta"

    get celebration_url

    assert_select "h1", text: /NÍVEL COMPLETO/
    assert_select "*", text: /Região Beta/
    assert_select "*", text: "80 km"
    assert_select "img[alt=?][src*='art/insignias/b2']", "Fase B2"
    assert_select "*", text: /fim do mundo conhecido/
    assert_select "*", text: /completou o mundo inteiro/, count: 0
  end

  test "semana conquistada mostra o selo, o número na região e as datas" do
    2.times { walk_on @user, 1, 2, minutes: 40 }
    walk_on @user, 0, 3                # a longa da semana 3
    celebrate_all @user, except: "week:a2:3"

    get celebration_url

    assert_select "h1", text: /Semana conquistada!/
    assert_select "h2", text: "Semana 3"
    assert_select "p", text: /21\/1 a 27\/1 · Fase 2: Fase A2/
    assert_select "img[alt=?][src*='art/seals/week']", "Selo da semana 3"
    assert_select ".stat", text: /\+50\s+XP/
    assert_select "button", text: "Continuar"
  end

  test "clique duplo ou chave estranha não quebra" do
    walk_on @user, 1, 8

    post celebration_url, params: { key: "landmark:a1_mark" }
    post celebration_url, params: { key: "landmark:a1_mark" }
    post celebration_url, params: { key: "phase:b2" }
    post celebration_url, params: { key: "qualquer coisa" }

    assert_redirected_to celebration_url
    assert_equal [ "landmark:a1_mark" ], @user.celebrations.pluck(:key)
  end
end
