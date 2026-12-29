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
end
