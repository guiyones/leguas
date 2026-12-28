require "test_helper"

class MapsHelperTest < ActionView::TestCase
  setup do
    play_test_world on: "2030-01-10"
    @region, @next_region = World.current.regions
  end

  test "um nó por fase, de baixo pra cima na trilha do mundo" do
    nodes = world_nodes(@region)

    assert_equal @region.phases, nodes.map(&:first)
    assert_equal [ 140, 570 ], nodes.first.last
    assert_equal [ 140, 60 ], nodes.last.last
  end

  test "no mapa deitado os nós vão da esquerda pra direita" do
    nodes = world_nodes(@region, :wide).map(&:last)

    assert_equal [ 120, 330 ], nodes.first
    assert_equal [ 830, 72 ], nodes.last
    assert_equal nodes.map(&:first).sort, nodes.map(&:first)
  end

  test "rótulo do mapa em pé fica do lado livre, no deitado fica embaixo do nó" do
    assert_equal [ 78, 104, "start" ], world_label(:tall, 60, 100, nil)
    assert_equal [ 162, 100, "end" ], world_label(:tall, 180, 100, "vencida")
    assert_equal [ 400, 130, "middle" ], world_label(:wide, 400, 100, nil)
  end

  test "trilha dourada vai até o nó da fase atual" do
    user = users(:viajante)
    assert_equal 1, world_walked_fraction(@region, user.journey)          # A2, o segundo nó de dois

    travel_to Date.new(2030, 2, 5).noon
    assert_equal 0, world_walked_fraction(@next_region, user.journey)     # B1, o primeiro
  end

  test "região completa ou já passada tem a trilha toda dourada" do
    user = users(:viajante)
    travel_to Date.new(2030, 2, 5).noon
    assert_equal 1, world_walked_fraction(@region, user.journey)

    travel_whole_world user
    assert_equal 1, world_walked_fraction(@next_region, user.journey)
  end

  test "região que ainda não começou fica sem trilha dourada" do
    assert_equal 0, world_walked_fraction(@next_region, users(:viajante).journey)
  end

  test "rótulo fica do lado livre do nó" do
    assert_equal [ 78, "start" ], world_label_position(60)
    assert_equal [ 162, "end" ], world_label_position(180)
  end

  test "legenda do nó" do
    phase, legendary = @next_region.phases

    assert_equal "vencida", world_node_caption(phase, :completed, here: false)
    assert_equal "você está aqui", world_node_caption(phase, :completed, here: true)
    assert_equal "você está aqui", world_node_caption(phase, :current, here: true)
    assert_equal "o chefe espera", world_node_caption(phase, :boss, here: true)
    assert_nil world_node_caption(phase, :upcoming, here: false)
    assert_nil world_node_caption(phase, :passed, here: false)
    assert_equal "lendária", world_node_caption(legendary, :upcoming, here: false)
  end
end
