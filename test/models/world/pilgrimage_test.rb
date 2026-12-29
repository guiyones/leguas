require "test_helper"

class World::PilgrimageTest < ActiveSupport::TestCase
  setup { @pilgrimage = World.load(World::ROOT).pilgrimage }

  test "tem nome, ano e fim" do
    assert_equal "Caminho da Fé", @pilgrimage.name
    assert_equal 2027, @pilgrimage.year
    assert_equal Date.new(2027, 5, 7), @pilgrimage.ends_on
    assert_equal "Caminho da Fé, 2027", @pilgrimage.title
  end

  test "a altitude vai de Águas da Prata a Aparecida" do
    assert_equal [ 0, 853 ], @pilgrimage.altitudes.first
    assert_equal 853, @pilgrimage.altitude_at(0)
    assert_equal 1820, @pilgrimage.altitude_at(226)
    assert_equal 580, @pilgrimage.altitude_at(288)
  end

  test "entre dois pontos do perfil a altitude é proporcional" do
    pilgrimage = test_world.pilgrimage

    assert_equal 600, pilgrimage.altitude_at(5)
    assert_equal 650, pilgrimage.altitude_at(BigDecimal("20"))
    assert_kind_of Float, pilgrimage.altitude_at(20)
  end

  test "antes do começo e depois do fim vale a ponta do perfil" do
    assert_equal 500, test_world.pilgrimage.altitude_at(-1)
    assert_equal 400, test_world.pilgrimage.altitude_at(101)
  end

  test "o mundo montado sem peregrinação não tem nenhuma" do
    assert_nil World.new([ world_data("01_alpha") ]).pilgrimage
  end

  test "não pode terminar antes de a última região começar" do
    error = assert_raises(World::Invalid) { build_world("ends_on" => Date.new(2030, 2, 3)) }

    assert_match "ends_on", error.message
    assert build_world("ends_on" => Date.new(2030, 2, 4)).pilgrimage
  end

  test "o fim precisa ser uma data" do
    assert_raises(World::Invalid) { build_world("ends_on" => nil) }
  end

  test "o perfil de altitude vai do km 0 ao fim do mundo" do
    [ [], nil, [ [ 1, 500 ], [ 100, 400 ] ], [ [ 0, 500 ], [ 99.9, 400 ] ], [ [ 0, 500 ], [ 100.1, 400 ] ] ].each do |altitudes|
      assert_raises(World::Invalid, altitudes.inspect) { build_world("altitudes" => altitudes) }
    end
  end

  test "um ponto do perfil fora de ordem é recusado" do
    error = assert_raises(World::Invalid) { build_world("altitudes" => [ [ 0, 500 ], [ 60, 450 ], [ 40, 420 ], [ 100, 400 ] ]) }

    assert_match "km crescente", error.message
  end

  test "km repetido no perfil é recusado" do
    error = assert_raises(World::Invalid) { build_world("altitudes" => [ [ 0, 500 ], [ 50, 450 ], [ 50, 420 ], [ 100, 400 ] ]) }

    assert_match "km crescente", error.message
  end

  test "um ponto do perfil sem altitude é recusado" do
    [ [ 50 ], [ 50, nil ], [ 50, "420" ], 50 ].each do |point|
      error = assert_raises(World::Invalid, point.inspect) { build_world("altitudes" => [ [ 0, 500 ], point, [ 100, 400 ] ]) }

      assert_match "pares", error.message
    end
  end

  private
    def build_world(changes)
      data = { "name" => "Caminho Alfa", "year" => 2030, "ends_on" => Date.new(2030, 3, 31),
        "altitudes" => [ [ 0, 500 ], [ 100, 400 ] ] }

      World.new([ world_data("01_alpha"), world_data("02_beta") ], pilgrimage: data.merge(changes))
    end
end
