require "test_helper"

class TrophiesControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-23"
    sign_in :viajante
    @user = users(:viajante)
  end

  test "um bloco por região, com o nome do troféu e todas as fases" do
    get trophies_url

    assert_response :success
    assert_select "[data-region]", 2
    assert_select "[data-region=alpha]" do
      assert_select "h2", text: "Alfa"
      assert_select "[data-insignia]", 2
    end
    assert_select "[data-region=beta] h2", text: "Beta"
  end

  test "sem nenhuma insígnia, todas aparecem como ainda não conquistadas" do
    travel_to Date.new(2030, 1, 10).noon

    get trophies_url

    assert_select "[data-insignia][data-won=false]", text: /ainda não conquistada/, count: 4
    assert_select "[data-insignia] img", 0
    assert_no_match "Insígnia A2", response.body
  end

  test "insígnia conquistada com a arte, as outras sem" do
    walk_on @user, 1, 12               # derruba o Chefe A2

    get trophies_url

    assert_select "[data-insignia=a2][data-won=true] img[src*='art/insignias/a2']"
    assert_select "[data-insignia][data-won=false]", 3
  end

  test "nove fases em duas regiões" do
    World.current = world_with_nine_phases

    get trophies_url

    assert_response :success
    assert_select "[data-region=alpha] [data-insignia]", 4
    assert_select "[data-region=beta] [data-insignia]", 5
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

  test "certificado desabilitado antes do fim da região" do
    get trophies_url

    assert_select "[disabled]", text: /ao completar a região/, count: 2
    assert_select "[data-testid=certificate]", count: 0
  end

  test "certificado só da região concluída" do
    walk_on @user, 2, 60
    walk_on @user, 1, 12

    get trophies_url

    assert_select "[data-region=alpha] [data-testid=certificate]", text: /Região Alfa/
    assert_select "[data-region=beta] [data-testid=certificate]", 0
    assert_select "[data-region=beta] [disabled]", text: /ao completar a região/
  end

  test "cada certificado conta os km e as datas da sua região" do
    walk_on @user, 9, on: Date.new(2030, 1, 2)
    travel_whole_world @user

    get trophies_url

    assert_select "[data-region=alpha] [data-testid=certificate]" do
      assert_select "*", text: /#{@user.name}/
      assert_select ".stat", text: /72\s+km/
      assert_select "p", text: /\ADe #{short Date.new(2030, 1, 7)}\s+a #{short Date.new(2030, 2, 3)}\z/
    end
    assert_select "[data-region=beta] [data-testid=certificate]" do
      assert_select ".stat", text: /80\s+km/
      assert_select "p", text: "De #{short Date.new(2030, 2, 4)}"   # sem fim no calendário
    end
  end

  test "certificado sem a data final enquanto a região não acaba no calendário" do
    walk_on @user, 2, 60
    walk_on @user, 1, 12

    get trophies_url

    assert_select "[data-region=alpha] [data-testid=certificate] p", text: "De #{short Date.new(2030, 1, 21)}"
  end

  test "região concluída depois das datas dela: km e datas param no fim dela" do
    walk_on @user, 60, on: Date.new(2030, 1, 8)
    travel_to Date.new(2030, 2, 6).noon
    walk_on @user, 0, 12               # derruba o Chefe A2 já na Beta

    get trophies_url

    assert_select "[data-region=alpha] [data-testid=certificate]" do
      assert_select ".stat", text: /60\s+km/
      assert_select "p", text: /\ADe #{short Date.new(2030, 1, 8)}\s+a #{short Date.new(2030, 2, 3)}\z/
    end
  end

  test "região vencida sem nenhuma caminhada nas datas dela conta do começo dela" do
    World.current = World.new([ alpha_data.merge("phases" => [ alpha_data["phases"].last ]), world_data("02_beta") ])
    travel_to Date.new(2030, 2, 6).noon
    walk_on @user, 0, 12

    get trophies_url

    assert_select "[data-region=alpha] [data-testid=certificate] p", text: /\ADe #{short Date.new(2030, 1, 7)}\s+a #{short Date.new(2030, 2, 3)}\z/
  end

  test "menu leva aos troféus" do
    get root_url

    assert_select "a[href=?]", trophies_path, text: "Troféus"
  end

  private
    def short(date) = I18n.l(date, format: :short)

    def alpha_data = world_data("01_alpha")
    def world_data(file) = YAML.load_file(Rails.root.join("test/world/#{file}.yml"), permitted_classes: [ Date ])

    def world_with_nine_phases
      World.new([ alpha_data, world_data("02_beta") ].zip([ 2, 3 ]).map do |data, extra|
        added = Array.new(extra) { { "key" => "#{data["key"]}_#{it}", "name" => "Extra #{it}", "km" => 5 } }
        data.merge("phases" => data["phases"] + added)
      end)
    end
end
