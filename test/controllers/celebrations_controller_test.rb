require "test_helper"

class CelebrationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-22"   # semana 3: o ensaio A2 já vale
    sign_in :viajante
    @user = users(:viajante)
  end

  test "sem pendência volta à Semana, mesmo com um ensaio à espera" do
    get celebration_url

    assert_redirected_to root_url
  end

  test "a caminhada que rende cidade, semana e ensaio abre uma página com os três, e Continuar não volta a ela" do
    2.times { walk_on @user, 1, 2, minutes: 40 }
    post walks_url, params: { walk: { km: "12", walked_on: Date.current.iso8601 } }
    assert_redirected_to celebration_url

    get celebration_url
    assert_select "h1", text: "Três conquistas de uma vez"
    assert_select "p", text: "Da caminhada de 22 de janeiro"
    assert_equal [ "Insígnia A2", "Semana 3 completa", "Marco A1" ], css_select(".achievements h2").map(&:text)
    assert_equal %w[ phase:a2 week:a2:3 landmark:a1_mark ], shown_keys

    post celebration_url, params: { keys: shown_keys }
    assert_redirected_to root_url
    follow_redirect!
    assert_response :success
    assert_select "[data-testid=dashboard]"

    get celebration_url
    assert_redirected_to root_url
  end

  test "dez pendentes ficam em uma página" do
    with_world world_with_eight_more_towns do
      walk_on @user, 1, 60
      get celebration_url

      assert_select "h1", text: "Dez conquistas de uma vez"
      assert_select ".achievements li", 10
      assert_equal 10, shown_keys.size
    end
  end

  test "na lista a arte é decorativa: o texto ao lado já diz a conquista" do
    walk_on @user, 0, 12
    get celebration_url

    assert_operator css_select(".achievements li").size, :>, 1
    css_select(".achievements li").each { assert_includes %w[ svg img ], it.at_css("div[aria-hidden=true]")&.first_element_child&.name }
  end

  test "uma cidade mostra o carimbo grande e a história" do
    walk_on @user, 1, 8
    get celebration_url

    assert_select "h1", text: "Você chegou a Marco A1"
    assert_select "p", text: "Carimbo novo, em 21 de janeiro"
    assert_select "p", text: "História do marco A1."
    assert_select "svg[role=img][aria-label=?]", "Carimbo de Marco A1, em 21 jan 2030"
    assert_select "button", text: "Continuar"
    assert_select ".celebration-profile", 1
  end

  test "um ensaio mostra a insígnia grande" do
    walk_on @user, 0, 12
    celebrate_all @user, except: "phase:a2"
    get celebration_url

    assert_select "h1", text: "Chefe A2 cumprido"
    assert_select "p", text: "Insígnia A2, em 22 de janeiro"
    assert_select "img[alt=?][src*='art/rehearsals/a2']", "Insígnia Insígnia A2"
  end

  test "uma semana mostra o carimbo dela e as datas" do
    2.times { walk_on @user, 1, 2, minutes: 40 }
    walk_on @user, 0, 3                # a longa da semana 3
    celebrate_all @user, except: "week:a2:3"
    get celebration_url

    assert_select "h1", text: "Semana 3 completa"
    assert_select "p", text: "De 21 a 27 de janeiro"
    assert_select "p", text: "Todos os itens da semana feitos."
    assert_select "svg[role=img][aria-label=?]", "Carimbo da semana 3"
  end

  test "a chegada mostra o certificado" do
    travel_whole_world @user
    celebrate_all @user, except: %w[ region:beta landmark:b2_mark ]
    get celebration_url

    assert_select "[data-testid=certificate]", 1
    assert_select "h1", text: "Você chegou ao Beta"
    assert_select ".achievements", 0
    assert_equal %w[ region:beta landmark:b2_mark ], shown_keys
  end

  test "conquista que chegou entre a tela e o clique ainda festeja" do
    walk_on @user, 1, 8
    get celebration_url
    keys = shown_keys
    walk_on @user, 0, 12

    post celebration_url, params: { keys: keys }
    assert_equal %w[ landmark:a1_mark ], @user.celebrations.pluck(:key)

    get root_url
    assert_redirected_to celebration_url
    follow_redirect!
    assert_select "h1", text: "Chefe A2 cumprido"
  end

  test "clique duplo, chave estranha ou nenhuma não quebra" do
    walk_on @user, 1, 8

    [ { keys: [ "phase:b2", "qualquer coisa", "phase:a1" ] }, { keys: { a: "1" } }, { keys: "phase:b2" }, {} ].each do |params|
      post celebration_url, params: params
      assert_redirected_to root_url
      assert_empty @user.celebrations.reload
    end

    2.times { post celebration_url, params: { keys: [ "landmark:a1_mark" ] } }
    assert_redirected_to root_url
    assert_equal [ "landmark:a1_mark" ], @user.celebrations.reload.pluck(:key)
  end

  test "mundo sem peregrinação festeja sem o perfil" do
    with_world World.new([ world_data("01_alpha") ]) do
      walk_on @user, 1, 8
      get celebration_url

      assert_select "h1", text: "Você chegou a Marco A1"
      assert_select ".celebration-profile", 0
    end
  end

  private
    def shown_keys = css_select("input[name='keys[]']").map { it["value"] }

    # Com as chaves do mundo de verdade, que têm carimbo. Mais o ensaio e o Marco A2, são dez.
    def world_with_eight_more_towns
      data = world_data("01_alpha")
      data["phases"].first["landmarks"] = World.load(World::ROOT).landmarks.first(8).map.with_index(1) { |town, km| { "key" => town.key, "name" => town.name, "at_km" => km, "story" => town.story } }
      World.new([ data ])
    end
end
