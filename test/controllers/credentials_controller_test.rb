require "test_helper"

class CredentialsControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-10"
    sign_in :viajante
    @user = users(:viajante)
  end

  test "a capa traz a rota, a largada, os carimbos e os km" do
    log_walks @user, 5, 3.5

    get credential_url

    assert_response :success
    assert_select "title", "Credencial · Rumo"
    assert_select "h1", text: "Credencial do peregrino"
    assert_equal [ "Rota Caminho Alfa", "Largada 4 de fevereiro de 2030", "Carimbos 1 de 3", "Caminhados 8,5 km" ],
      css_select("[data-testid=cover] dl div").map { it.text.squish }
  end

  test "caminhada de antes do começo não entra na capa" do
    walk_on @user, 5, on: Date.new(2030, 1, 6)
    walk_on @user, 4, on: Date.new(2030, 1, 7)

    get credential_url

    assert_select "[data-testid=cover] dd", text: "4 km"
  end

  test "uma página para o treino, com a largada no fim, e outra para a viagem" do
    get credential_url

    assert_equal [ "O treino, até Marco A2", "A viagem, até Marco B2" ], css_select(".credential__page h2").map(&:text)
    assert_select ".credential__page:first-of-type .credential__departure", text: /Largada\s+4 de fevereiro/
    assert_select ".credential__departure", 1
  end

  test "cidade alcançada tem o carimbo com a data, e as outras o quadrado vazio" do
    walk_on @user, 8, on: Date.new(2030, 1, 9)

    get credential_url

    assert_select "[data-landmark=a1_mark][data-reached=true]", text: /Marco A1\s+km 4/ do
      assert_select "svg[role=img][aria-label=?]", "Carimbo de Marco A1, em 9 jan 2030", 1
      assert_select "textPath", text: "9 jan 2030"
      assert_select ".sr-only", 0
    end
    assert_select "[data-reached=false]", 2
    assert_select "[data-landmark=a2_mark][data-reached=false]", text: /Marco A2\s+km 15, ainda sem carimbo/ do
      assert_select "svg", 0
    end
    assert_select "[data-landmark=b2_mark]", text: /Marco B2\s+ter, 5\/2, ainda sem carimbo/
    assert_no_match "História do marco", response.body
  end

  test "ensaio cumprido mostra a insígnia, o nome e a data; os outros, a estrela da semana" do
    travel_to Date.new(2030, 1, 23).noon
    walk_on @user, 12, on: Date.new(2030, 1, 22)

    get credential_url

    assert_select "[data-rehearsal]", 3
    assert_select "[data-rehearsal=a2][data-done=true]", text: /Insígnia A2\s+Chefe A2\. Cumprido em 22\/1\./ do
      assert_select "img[src*='art/rehearsals/a2'][alt='']"
      assert_select ".week-symbol", 0
    end
    assert_select "[data-rehearsal=b1][data-done=false]", text: /Chefe B1\s+A partir de 4\/2\./ do
      assert_select "img", 0
      assert_select ".week-symbol--rehearsal"
    end
  end

  test "certificado sem link antes da chegada, mesmo com o treino completo" do
    walk_on @user, 60, on: Date.new(2030, 1, 9)

    get credential_url

    assert_select "[data-testid=certificate-box]", text: "Certificado da chegada"
    assert_select "a[href=?]", credential_certificate_path, 0
  end

  test "na chegada o quadro do certificado traz a cidade e a data, e abre o certificado" do
    travel_to Date.new(2030, 2, 12).noon
    walk_on @user, 40, on: Date.new(2030, 2, 4)
    walk_on @user, 30, on: Date.new(2030, 2, 6)

    get credential_url

    assert_select "a[data-testid=certificate-box][href=?]", credential_certificate_path, text: /Certificado da chegada\s+Marco B2, 6 de fevereiro de 2030/
  end

  test "antes do fim não há peregrinações feitas" do
    travel_to Date.new(2030, 3, 31).noon

    get credential_url

    assert_select "h1", text: "Credencial do peregrino"
    assert_no_match "Peregrinações feitas", response.body
  end

  test "terminada, sem próxima, a Credencial mostra só as peregrinações feitas" do
    walk_whole_trip
    travel_to Date.new(2030, 4, 1).noon

    get credential_url

    assert_select "h1", { text: "Peregrinações feitas", count: 1 }
    assert_select "h1", 1
    assert_select "[data-testid=cover], .credential__page, [data-rehearsal]", 0
    assert_select "[data-pilgrimage]", 1
    assert_select "[data-pilgrimage=world]" do
      assert_select "h2", text: "Caminho Alfa"
      assert_select "p", text: "4 a 5 de fevereiro de 2030"
      assert_select "p", text: "De Marco A2 a Marco B2"
      assert_equal [ "Carimbo de Marco A1, em 9 jan 2030", "Marco A2, sem carimbo", "Carimbo de Marco B2, em 4 fev 2030" ],
        css_select("[data-pilgrimage] li [role=img]").map { it["aria-label"] }
      assert_select "a[data-testid=certificate-box][href=?]", credential_certificate_path(pilgrimage: "world"), text: /Certificado da chegada\s+Marco B2\s+6 de fevereiro de 2030/
      assert_equal [ "na viagem, em 2 dias 72,5 km", "no treino 24 km", "semanas com carimbo 0 de 4", "ensaios cumpridos 1 de 3" ],
        css_select("[data-pilgrimage] dl div").map { it.text.squish }
      assert_select "a[href=?]", walks_path(pilgrimage: "world"), text: "Ver as caminhadas"
    end
  end

  test "sem a viagem completa, o quadro do certificado fica só com o título, sem link" do
    walk_on @user, BigDecimal("65.5"), on: Date.new(2030, 2, 4)
    travel_to Date.new(2030, 4, 1).noon

    get credential_url

    assert_equal "Certificado da chegada", css_select("div[data-testid=certificate-box]").text.squish
    assert_select "a[data-testid=certificate-box]", 0
    assert_select "[data-pilgrimage] dl div:first-child", text: /na viagem, em 1 dia\s+65,5 km/
  end

  test "terminada sem nada andado abre com zeros" do
    travel_to Date.new(2030, 4, 1).noon

    get credential_url

    assert_equal [ "na viagem 0 km", "no treino 0 km", "semanas com carimbo 0 de 4", "ensaios cumpridos 0 de 3" ], css_select("[data-pilgrimage] dl div").map { it.text.squish }
    assert_select "[data-pilgrimage] .stamp", 0
  end

  test "com outra em curso, a credencial dela vem em cima, e a terminada embaixo" do
    walk_whole_trip
    play_two_test_worlds on: "2030-04-20"
    walk_on @user, 6, on: Date.new(2030, 4, 16)

    get credential_url

    assert_select "h1", { text: "Credencial do peregrino", count: 1 }
    assert_select "[data-testid=cover]", text: /Caminho Gama.*1 de 3\s+Caminhados\s+6 km/m
    assert_select "h2", text: "Peregrinações feitas"
    assert_select "[data-pilgrimage]", 1
    assert_select "[data-pilgrimage=world]" do
      assert_select "h3", text: "Caminho Alfa"
      assert_select "a[href=?]", credential_certificate_path(pilgrimage: "world")
      assert_select "dd", text: "72,5 km"
    end
  end

  test "terminadas as duas, a mais nova vem primeiro, e nenhuma se repete em cima" do
    play_two_test_worlds on: "2030-05-02"
    [ "2030-02-04", "2030-04-29" ].each { walk_on @user, 70, on: Date.parse(it) }

    get credential_url

    assert_equal %w[ world_next world ], css_select("[data-pilgrimage]").map { it["data-pilgrimage"] }
    assert_equal %w[ world_next world ].map { credential_certificate_path(pilgrimage: it) }, css_select("a[data-testid=certificate-box]").map { it["href"] }
    assert_select "[data-testid=cover]", 0
    ids = css_select("[id]").map { it["id"] }
    assert_equal ids.uniq, ids
  end

  test "sem viagem no mundo a credencial fica só com o treino" do
    World.current = World.new([ world_data("01_alpha") ])

    get credential_url

    assert_response :success
    assert_select ".credential__page", 1
    assert_select ".credential__departure, [data-testid=certificate-box]", 0
  end

  test "Diário e Troféus levam à Credencial" do
    %w[ /journal /trophies ].each do |path|
      get path
      assert_redirected_to credential_url
    end
  end

  private
    # 24 km de treino, com o ensaio, e a viagem até o fim, com 2,5 km a mais.
    def walk_whole_trip
      walk_on @user, 12, on: Date.new(2030, 1, 9)
      walk_on @user, 12, on: Date.new(2030, 1, 22)
      walk_on @user, 40, on: Date.new(2030, 2, 4)
      walk_on @user, BigDecimal("32.5"), on: Date.new(2030, 2, 6)
    end
end
