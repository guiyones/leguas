require "test_helper"

class Credentials::CertificatesControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-02-12"
    sign_in :viajante
    @user = users(:viajante)
  end

  test "sem a viagem completa volta à Credencial" do
    walk_on @user, 60, on: Date.new(2030, 1, 9)
    walk_on @user, 69.9, on: Date.new(2030, 2, 4)

    get credential_certificate_url

    assert_redirected_to credential_url
  end

  test "o certificado traz o nome, o percurso, as datas, os carimbos da viagem e os km" do
    walk_on @user, 31.2, on: Date.new(2030, 1, 9)
    walk_on @user, 40, on: Date.new(2030, 2, 4)
    walk_on @user, 32.5, on: Date.new(2030, 2, 6)

    get credential_certificate_url

    assert_response :success
    assert_select "title", "Certificado da chegada · Rumo"
    assert_select "nav[aria-label=Telas] a[aria-current=true]", text: "Credencial"
    assert_select "main a[href=?]", credential_path, text: "Voltar à Credencial"
    assert_select "[data-testid=certificate]" do
      assert_select "h1", text: "Certificado da chegada"
      assert_select "strong", text: @user.name
      assert_select "p", text: /caminhou de Marco A2 a Marco B2 pelo Caminho Alfa,\s+de 4 a 6 de fevereiro de 2030\./
      assert_select ".stamp", 1
      assert_select "div", text: /na viagem, em 2 dias\s+72,5 km/
      assert_select "div", text: /no treino, em 4 semanas\s+31,2 km/
    end
  end

  test "com outra em curso, o da terminada abre pela chave dela" do
    play_two_test_worlds on: "2030-04-20"
    walk_on @user, 70, on: Date.new(2030, 2, 4)

    get credential_certificate_url(pilgrimage: "world")
    assert_response :success
    assert_select "[data-testid=certificate]", text: /pelo Caminho Alfa/

    get credential_certificate_url
    assert_redirected_to credential_url
  end

  test "terminada, sem outra em curso, o certificado abre com ou sem a chave" do
    walk_on @user, 70, on: Date.new(2030, 2, 4)
    travel_to Date.new(2030, 4, 1).noon

    [ credential_certificate_url, credential_certificate_url(pilgrimage: "world") ].each do |url|
      get url
      assert_select "[data-testid=certificate]", text: /pelo Caminho Alfa/
    end
  end

  test "terminada sem a viagem completa volta à Credencial" do
    play_two_test_worlds on: "2030-04-20"

    get credential_certificate_url(pilgrimage: "world")

    assert_redirected_to credential_url
  end

  test "peregrinação desconhecida volta ao endereço sem ela" do
    get credential_certificate_url(pilgrimage: "xyz")

    assert_redirected_to credential_certificate_url
  end

  test "viagem feita num dia só" do
    walk_on @user, 70, on: Date.new(2030, 2, 4)

    get credential_certificate_url

    assert_select "p", text: /pelo Caminho Alfa,\s+em 4 de fevereiro de 2030\./
    assert_select "dt", text: "na viagem, em 1 dia"
  end
end
