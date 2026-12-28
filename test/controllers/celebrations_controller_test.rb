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

  test "sequência: carimbo e depois início" do
    walk_on @user, 1, 4
    celebrate_all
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
    celebrate_all except: "phase:a2"

    get celebration_url

    assert_select "h1", text: /Chefe derrotado!/
    assert_select "*", text: /Fase A2/
    assert_select "*", text: /Insígnia A2/
    assert_select "img[alt=?][src*='art/insignias/a2']", "Insígnia Fase A2"
  end

  test "título novo mostra o retrato" do
    walk_on @user, 1, 80
    celebrate_all except: "title:andarilho"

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
    celebrate_all except: "region:alpha"

    get celebration_url

    assert_select "h1", text: /NÍVEL COMPLETO/
    assert_select "h2", text: "Região Alfa"
    assert_select "*", text: /A próxima região te espera: Região Beta/
  end

  test "última região completa é o fim do mundo conhecido" do
    travel_whole_world @user
    celebrate_all except: "region:beta"

    get celebration_url

    assert_select "h1", text: /NÍVEL COMPLETO/
    assert_select "*", text: /Região Beta/
    assert_select "*", text: /70 km/
    assert_select "img[alt=?][src*='art/insignias/b2']", "Fase B2"
    assert_select "*", text: /fim do mundo conhecido/
    assert_select "*", text: /completou o mundo inteiro/, count: 0
  end

  test "semana conquistada mostra o selo, o número na região e as datas" do
    walk_on @user, 1, 2, minutes: 40
    walk_on @user, 0, 3, minutes: 40   # a segunda de 40 min e a longa da semana 3
    celebrate_all except: "week:a2:3"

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

  private
    def celebrate_all(except: nil)
      @user.reload.pending_celebration_keys.excluding(except).each { @user.celebrate(it) }
    end
end
