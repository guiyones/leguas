require "test_helper"

class TrophiesControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-23"
    sign_in :viajante
    @user = users(:viajante)
  end

  test "encaixes refletem as fases" do
    walk_on @user, 1, 12               # derruba o Chefe A2
    travel_to Date.new(2030, 1, 24).noon

    get trophies_url

    assert_response :success
    assert_select "[data-slot=a2][data-state=filled]"
    %w[ a1 b1 b2 ].each { assert_select "[data-slot=#{it}][data-state=empty]" }
    assert_select "svg[aria-label*=?]", "Insígnia A2"
  end

  test "fase atual ganha o anel" do
    travel_to Date.new(2030, 1, 10).noon

    get trophies_url

    assert_select "[data-slot=a2][data-state=current]"
  end

  test "título da página" do
    get trophies_url

    assert_select "title", "Troféus · Léguas"
  end

  test "insígnia com data do chefe derrotado" do
    walk_on @user, 1, 12

    get trophies_url

    assert_select "*", text: "Insígnia A2"
    assert_select "*", text: "Fase 2 vencida · #{I18n.l(Date.new(2030, 1, 22), format: :short)}"
  end

  test "insígnia de fase sem chefe não tem data" do
    walk_on @user, 1, 20               # km 10 no mapa: fim da A1

    get trophies_url

    assert_response :success
    assert_select "p", text: "Fase 1 vencida"
  end

  test "certificado desabilitado antes do fim" do
    get trophies_url

    assert_select "[disabled]", text: /ao completar a trilha/
    assert_select "[data-testid=certificate]", count: 0
  end

  test "certificado no fim conta do começo do jogo" do
    walk_on @user, 9, on: Date.new(2030, 1, 2)
    travel_whole_world @user
    journey = @user.journey

    get trophies_url

    assert_select "[data-testid=certificate]" do
      assert_select "*", text: /#{@user.name}/
      assert_select "*", text: /152 km/
      assert_select "*", text: /#{I18n.l(Date.new(2030, 1, 7), format: :short)}/
      assert_select "*", text: /#{I18n.l(journey.boss_defeated_on(World.current.phases.last), format: :short)}/
    end
  end

  test "certificado sem a data final quando a última fase não tem chefe" do
    data = YAML.load_file(Rails.root.join("test/world/01_alpha.yml"), permitted_classes: [ Date ])
    data["phases"].reverse!            # a A1, sem chefe, fica por último
    World.current = World.new([ data ])
    travel_whole_world @user

    get trophies_url

    assert_response :success
    assert_select "[data-testid=certificate] p", text: "De #{I18n.l(Date.new(2030, 1, 7), format: :short)}"
  end

  test "menu leva aos troféus" do
    get root_url

    assert_select "a[href=?]", trophies_path, text: "Troféus"
  end
end
