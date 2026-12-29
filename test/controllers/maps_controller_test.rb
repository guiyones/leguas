require "test_helper"

class MapsControllerTest < ActionDispatch::IntegrationTest
  setup do
    play_test_world on: "2030-01-10"   # semana 1 da Região Alfa, fase A2
    sign_in :viajante
    @user = users(:viajante)
  end

  test "mostra a região com a situação dela" do
    get map_url

    assert_response :success
    assert_select "[data-region]", 1
    assert_select "[data-region=alpha][data-status=current]", text: /30 km no mapa/
  end

  test "antes do começo o mapa abre na primeira região" do
    travel_to Date.new(2030, 1, 1).noon
    walk_on @user, 1, 9

    get map_url

    assert_response :success
    assert_select "[data-region=alpha][data-status=current]"
    assert_select "#atual[data-phase=a2]", text: %r{0 / 20 km no mapa}
  end

  test "fases concluída, atual e futura" do
    walk_on @user, 1, 24               # km 12 no mapa

    get map_url

    assert_select "[data-phase=a1][data-status=completed]" do
      assert_select "img[alt=?][src*='art/insignias/a1']", "Insígnia Fase A1"
      assert_select "img[alt=?][src*='art/stamps/a1_mark']", "Carimbo Marco A1"
      assert_select "[data-landmark=a1_mark]", text: /Marco A1.*História do marco A1\./m
      assert_select "[data-landmark=a1_mark]", text: /ainda não alcançado|km 4/, count: 0
    end
    assert_select "#atual[data-phase=a2][data-status=current]" do
      assert_select "*", text: %r{2 / 20 km no mapa}
      assert_select "img[alt=?][src*='art/avatar/traveler']", "Tião"
      assert_select "[data-landmark=a2_mark]", text: /Marco ainda não alcançado,\s+Marco A2\s+· km 5 no mapa.*História do marco A2\./m do
        assert_select ".stamp-unknown", text: "?"
        assert_select "*", text: /\?\?\?/, count: 0
      end
      assert_select "img[src*='art/stamps/a2_mark']", count: 0
    end
  end

  test "fase que já passou sem ser concluída não parece trancada" do
    get map_url

    assert_select "[data-phase=a1][data-status=passed]" do
      assert_select "img[src*='art/insignias/a1']:not(.art-locked)"
    end
    assert_select "[data-layout=tall] .world-map__node--upcoming", 0
  end

  test "fase futura fica trancada e com o chefe escondido" do
    travel_to Date.new(2030, 2, 5).noon
    World.current = world_with_hidden_boss

    get map_url

    assert_select "[data-phase=b2][data-status=upcoming]" do
      assert_select "img.art-locked[src*='art/insignias/b2']"
      assert_select "[data-boss=hidden]", text: /\?\?\?/
    end
    assert_no_match "Chefe B2", response.body
    assert_match "Chefe B1", response.body
  end

  test "fase atual antes da semana do chefe não conta quem ele é" do
    get map_url

    assert_select "#atual[data-phase=a2] [data-boss=hidden]", text: "Chefe: ???"
    assert_no_match "Chefe A2", response.body
  end

  test "mundo completo não tem fase atual" do
    travel_whole_world @user

    get map_url

    assert_select "[data-region=beta][data-status=completed]"
    assert_select "#atual", 0
    assert_select "[data-layout=tall] [data-world-phase][data-status=completed]", 2
    assert_select "[data-world-phase]", text: /você está aqui/, count: 0
  end

  test "região concluída na chegada, com o chefe ainda esperando" do
    travel_to Date.new(2030, 1, 22).noon
    walk_on @user, 60, on: Date.new(2030, 1, 10)   # antes de o chefe aparecer

    get map_url

    assert_select "[data-region=alpha][data-status=completed]", text: /Concluída/
    assert_select "#atual[data-phase=a2][data-status=boss]"
  end

  test "fase com chefe esperando" do
    travel_to Date.new(2030, 1, 21).noon

    get map_url

    assert_select "#atual[data-phase=a2][data-status=boss]" do
      assert_select "[data-boss=waiting]", text: /Chefe A2/
    end
    assert_select "[data-world-phase=a2][data-status=boss] .world-map__ember"
  end

  test "com o chefe derrotado na semana dele o viajante continua na fase" do
    travel_to Date.new(2030, 1, 23).noon
    walk_on @user, 1, 12

    get map_url

    assert_select "#atual[data-phase=a2][data-status=completed]" do
      assert_select "img[src*='art/avatar/traveler']"
    end
    assert_select "[data-layout=tall] [data-world-phase=a2][data-status=completed]", text: /você está aqui/ do
      assert_select "image[href*='art/avatar/traveler']", 1
      assert_select "image[href*='art/insignias/a2']", 1
    end
  end

  test "chefe esperando numa fase onde o viajante não está fica sem o viajante" do
    travel_to Date.new(2030, 2, 5).noon   # Beta: os dois chefes esperam, o viajante está em B1

    get map_url

    assert_select "#atual[data-phase=b1]"
    assert_select "[data-layout=tall] [data-world-phase=b2][data-status=boss]", text: /o chefe espera/ do
      assert_select ".world-map__ember", 1
      assert_select "image[href*='art/avatar/traveler']", 0
    end
  end

  test "detalhes da fase mostram foco, bônus e semanas com número e datas" do
    get map_url

    assert_select "[data-phase=a2]" do
      assert_select "*", text: /Foco A2/
      assert_select "*", text: /Bônus A2/
      assert_select "[data-week]", 4
      assert_select "[data-week='2']", text: /Semana 2 · 14\/1 a 20\/1/ do
        assert_select "dt", text: "Longa do plano"
        assert_select "dt", text: "Mochila"
        assert_select "dd", text: "Longa 2"
        assert_select "dt", text: "Escada"
        assert_select "dd", text: "Sem escada"
      end
      assert_select "[data-week='4']", text: /Semana 4 · 28\/1 a 3\/2 · alívio/
    end
  end

  test "semana conquistada ganha o visto" do
    2.times { walk_on @user, 2, 2, minutes: 40 }
    walk_on @user, 1, 3

    get map_url

    assert_select "[data-week='1']", text: /✓/
    assert_select "[data-week='2']", text: /✓/, count: 0
  end

  test "semana sem escada não lista escada" do
    World.current = world_with { |data| data["phases"].second["weeks"].first["stairs"] = "não" }

    get map_url

    assert_select "[data-week='1'] dt", text: "Escada", count: 0
    assert_select "[data-week='2'] dt", text: "Escada"
  end

  test "mapa do mundo com um nó por fase" do
    walk_on @user, 1, 24

    get map_url

    assert_select "[data-testid=world][data-layout=tall]" do
      assert_select "[data-world-phase]", 2
      assert_select "[data-world-phase=a1][data-status=completed][href='#fase-a1']" do
        assert_select "image[href*='art/insignias/a1']"
      end
      assert_select "[data-world-phase=a2][data-status=current]", text: /você está aqui/
      assert_select "[data-world-phase]", text: /você está aqui/, count: 1
    end
    assert_select "#fase-a2 [data-phase=a2]"
  end

  test "no computador o mapa é deitado, da esquerda pra direita, com os mesmos nós" do
    walk_on @user, 1, 24

    get map_url

    assert_select "[data-testid=world][data-layout=wide]" do
      assert_select "[data-world-phase]", 2
      assert_select "[data-world-phase=a1][data-status=completed][href='#fase-a1']"
      assert_select "[data-world-phase=a2][data-status=current]", text: /você está aqui/
      assert_select "[fill='url(#world-map-wide-sky)']"
    end
    assert_select "[data-layout=tall] [fill='url(#world-map-tall-sky)']"
  end

  test "todo nó tem anel de foco" do
    get map_url

    assert_select "[data-world-phase] .world-map__focus-ring", 4
  end

  test "fase lendária tem o nó em cor de lenda" do
    travel_to Date.new(2030, 2, 5).noon

    get map_url

    assert_select "[data-world-phase=b2].world-map__node--legend", text: /Fase B2/
  end

  test "cada fase tem uma janela com os detalhes, aberta pelo nó do mapa" do
    get map_url

    assert_select "dialog[id^=fase-]", 2
    assert_select "dialog#fase-a1" do
      assert_select "[data-phase=a1]"
      assert_select "form[method=dialog] button[title=Fechar]", /Fechar/
    end
    assert_select "[data-world-phase=a1][href='#fase-a1'][data-action~='world-map#open']"
  end

  test "só o mapa, sem a lista de fases embaixo" do
    get map_url

    assert_select "details:not([name=place])", 0
    assert_select ".trail", 0
  end

  test "o mapa é o Caminho do topo" do
    get phase_url

    assert_select "nav a[href=?]", map_path, text: "Caminho"
  end

  test "mapa com a partida, os marcos das duas regiões e os dias da viagem" do
    get map_url

    assert_equal [ "Partida Alfa", "Marco A1", "Marco A2", "Marco B2" ], css_select("[data-testid=map] [data-place]").map { it["data-place"] }
    assert_select "[data-place='Partida Alfa'][aria-current=location]", text: /você está aqui/
    assert_select "[data-place='Marco A1']", text: /próximo marco, faltam 8 km/
    assert_select "[data-place='Marco B2']", text: /ter 5\/2/
  end

  test "mapa mostra os km andados de verdade e marca os marcos alcançados" do
    walk_on @user, 10, on: Date.new(2030, 1, 8)   # km 5 no mapa: passou do Marco A1

    get map_url

    assert_select "[data-testid=map]", text: /Você andou 10 km/
    assert_select "[data-place][data-reached=true]", 2
    assert_select "[data-place='Marco A1'][data-reached=true][aria-current=location]", text: /você está aqui/
    assert_select "[data-place='Marco A2'][data-reached=false]", text: /próximo marco, faltam 20 km/
    assert_select "[data-place][aria-current=location]", 1
  end

  test "na viagem, quem não terminou o treino está no fim da região 1, sem ganhar os marcos que pulou" do
    travel_to Date.new(2030, 2, 4).noon

    get map_url

    assert_select "[data-place='Marco A2'][aria-current=location][data-reached=false]"
    assert_select "[data-place='Marco B2']", text: /próximo marco, faltam 40 km/
  end

  test "no fim da região 1 antes da viagem, o primeiro marco dela mostra só o dia e os km" do
    travel_to Date.new(2030, 1, 16).noon
    6.times { walk_on @user, 10, on: Date.new(2030, 1, 7 + it) }

    get map_url

    assert_select "[data-place='Marco A2'][aria-current=location][data-reached=true]"
    assert_select "[data-place='Marco B2'] .place__notes", text: "ter 5/2, 40 km"
    assert_select "[data-testid=map]", text: /próximo marco/, count: 0

    travel_to Date.new(2030, 2, 4).noon
    get map_url
    assert_select "[data-place='Marco B2']", text: /próximo marco, faltam 40 km/
  end

  test "cada cidade abre a história dela, uma de cada vez, começando pela partida" do
    get map_url

    assert_select "[data-testid=map] details[name=place]:not([open])", 4
    assert_select "[data-place='Partida Alfa'] details" do
      assert_select "summary .place__name", text: "Partida Alfa"
      assert_select ".place__story", text: "História da partida."
    end
    assert_select "[data-place='Marco A2'] details .place__story", text: "História do marco A2."
  end

  test "as dicas aparecem só nas cidades da viagem, com os rótulos" do
    get map_url

    assert_select "[data-testid=map] dl", 1
    assert_select "[data-place='Marco B2'] details dl" do
      assert_equal [ "Onde dormir", "Apoio no trecho", "Altitude e relevo" ], css_select("[data-place='Marco B2'] dt").map { it.text.strip }
      assert_equal [ "Pousada B2", "Bar B2", "900 m" ], css_select("[data-place='Marco B2'] dd").map { it.text.strip }
    end
  end

  test "dica que falta não deixa rótulo vazio" do
    change_landmark("b2_mark") { it.delete("support") }

    get map_url

    assert_equal [ "Onde dormir", "Altitude e relevo" ], css_select("[data-place='Marco B2'] dt").map { it.text.strip }
  end

  test "a pousada indicada vem primeiro, em destaque, e as que já estavam viram outras opções" do
    change_landmark("b2_mark") { it["recommended"] = "Pousada indicada" }

    get map_url

    assert_equal [ "Indicação de quem fez o caminho", "Outras opções para dormir", "Apoio no trecho", "Altitude e relevo" ],
      css_select("[data-place='Marco B2'] dt").map { it.text.strip }
    assert_equal [ "Pousada indicada", "Pousada B2" ], css_select("[data-place='Marco B2'] dd").first(2).map { it.text.strip }
    assert_select "dt.place__recommended", count: 1, text: "Indicação de quem fez o caminho"
  end

  test "cidade sem história é só uma linha, sem botão" do
    change_landmark("b2_mark") { it.delete("story") }

    get map_url

    assert_select "[data-place='Marco B2'] .place__name", text: "Marco B2"
    assert_select "[data-place='Marco B2'] .place__notes", text: /ter 5\/2/
    assert_select "[data-place='Marco B2'] details", 0
  end

  test "só o próximo marco adianta a primeira frase da história" do
    change_landmark("a1_mark") { it["story"] = "Fica a 1.663 m de altitude. O resto só abrindo." }

    get map_url

    assert_select ".place__teaser", 1
    assert_select "[data-place='Marco A1'] summary .place__teaser", text: "Fica a 1.663 m de altitude."
    assert_select "[data-place='Marco A1'] .place__story", text: "Fica a 1.663 m de altitude. O resto só abrindo."
  end

  test "o endereço com uma cidade abre a história dela, e só a dela" do
    get map_url(place: "a2_mark")

    assert_response :success
    assert_select "[data-testid=map] details[open]", 1
    assert_select "[data-place='Marco A2'][data-controller=reveal] details[open]"
  end

  test "cidade que não existe abre o mapa normal" do
    [ { place: "xyz" }, { place: "" }, { place: [ "a2_mark" ] }, { place: { a: "b" } } ].each do |params|
      get map_url(params)

      assert_response :success
      assert_select "[data-testid=map] details", 4
      assert_select "[data-testid=map] details[open], [data-controller=reveal]", 0
    end
  end

  private
    def world_with(file = "01_alpha")
      data = world_data(file)
      yield data
      World.new([ data ])
    end

    # Beta com uma semana por fase: o chefe da segunda só aparece em 11/2.
    def world_with_hidden_boss
      world_with("02_beta") do |data|
        data["phases"].each.with_index(1) do |phase, number|
          phase["weeks"] = [ {} ]
          phase["boss"]["week"] = number
        end
      end
    end

    def change_landmark(key)
      regions = [ world_data("01_alpha"), world_data("02_beta") ]
      yield regions.flat_map { it["phases"] }.flat_map { it["landmarks"].to_a }.find { it["key"] == key }
      World.current = World.new(regions)
    end
end
