require "test_helper"

# Qual peregrinação é a do momento, com as duas pequenas: a de test/world vai de 7/1 a 31/3/2030,
# e a de test/world_next, de 15/4 a 1/5.
class World::ChoiceTest < ActiveSupport::TestCase
  test "a do momento é a em curso, senão a próxima, senão a última terminada" do
    { "2029-12-01" => "world", "2030-01-07" => "world", "2030-03-31" => "world",
      "2030-04-01" => "world_next", "2030-04-15" => "world_next", "2030-05-01" => "world_next",
      "2030-05-02" => "world_next" }.each do |date, key|
      play_two_test_worlds on: date

      assert_equal key, World.current.key, date
    end
  end

  test "sem próxima, a terminada continua sendo a do momento" do
    play_test_world on: "2030-04-01"

    assert_equal "world", World.current.key
    assert World.current.finished?
  end

  test "termina no dia seguinte ao último, e as terminadas ficam em ordem" do
    finished = { "2030-03-31" => [], "2030-04-01" => %w[ world ], "2030-05-01" => %w[ world ], "2030-05-02" => %w[ world world_next ] }

    finished.each do |date, keys|
      play_two_test_worlds on: date
      assert_equal keys, World.finished.map(&:key), date
    end
  end

  test "mundo sem peregrinação nunca termina" do
    travel_to Date.new(2040, 1, 1).noon

    assert_not World.new([ world_data("01_alpha") ]).finished?
  end

  test "a troca acontece à meia-noite, sem ler os arquivos de novo" do
    play_two_test_worlds on: "2030-03-31"
    first, second = World.all

    travel_to Time.zone.local(2030, 3, 31, 23, 59, 59)
    assert_same first, World.current

    travel_to Time.zone.local(2030, 4, 1)
    assert_same second, World.current
  end

  test "a peregrinação de uma chave, ou nenhuma" do
    play_two_test_worlds on: "2030-04-20"

    assert_equal World.finished.sole, World.find("world")
    assert_equal World.current, World.find("world_next")
    [ "xyz", "", nil ].each { assert_nil World.find(it) }
  end

  test "a peregrinação de um dia, ou nenhuma" do
    play_two_test_worlds on: "2030-04-20"

    assert_equal [ nil, "world", "world", nil, "world_next", nil ],
      %w[ 2030-01-06 2030-01-07 2030-03-31 2030-04-08 2030-04-15 2030-05-02 ].map { World.on(it.to_date)&.key }
  end

  test "as pastas com pilgrimage.yml entram em ordem de data, e as outras não" do
    in_root do |root|
      FileUtils.mv root.join("world"), root.join("z_primeira")
      FileUtils.mv root.join("world_next"), root.join("a_segunda")
      FileUtils.mkdir root.join("standby")
      FileUtils.cp Rails.root.join("test/world/01_alpha.yml"), root.join("standby")

      worlds = World.all(root: root)
      assert_equal %w[ z_primeira a_segunda ], worlds.map(&:key)
      assert_equal [ "Caminho Alfa", "Caminho Gama" ], worlds.map { it.pilgrimage.name }
    end
  end

  test "a partida é a única chave que se repete entre peregrinações" do
    in_root do |root|
      assert_equal %w[ start start ], World.all(root: root).map { it.start.key }
    end
  end

  test "cidade, trecho ou região com a mesma chave em duas peregrinações são inválidos" do
    { "c1_mark" => "a1_mark", "c1" => "a2", "gamma" => "beta" }.each do |key, repeated|
      in_root do |root|
        change(root.join("world_next/01_gamma.yml")) { it.sub("key: #{key}\n", "key: #{repeated}\n") }

        error = assert_raises(World::Invalid, repeated) { World.all(root: root) }
        assert_equal "chaves repetidas entre peregrinações: #{repeated}", error.message
      end
    end
  end

  test "peregrinações com datas sobrepostas são inválidas, dizendo quais" do
    in_root do |root|
      change(root.join("world/pilgrimage.yml")) { it.sub("2030-03-31", "2030-04-14") }
      assert_equal 2, World.all(root: root).size   # acaba na véspera da outra

      change(root.join("world/pilgrimage.yml")) { it.sub("2030-04-14", "2030-04-15") }
      error = assert_raises(World::Invalid) { World.all(root: root) }
      assert_equal "a peregrinação world_next começa em 2030-04-15, mas world só termina em 2030-04-15", error.message
    end
  end

  test "trocar o mundo num teste não fixa o mundo depois dele" do
    play_two_test_worlds on: "2030-03-31"
    with_world(next_test_world) { assert_equal "world_next", World.current.key }
    assert_equal "world", World.current.key

    travel_to Date.new(2030, 4, 1).noon
    assert_equal "world_next", World.current.key
  end

  test "com nil, voltam as peregrinações de verdade" do
    play_test_world on: "2030-01-10"
    World.current = nil
    assert_equal %w[ caminho_da_fe ], World.all.map(&:key)

    play_test_world on: "2030-01-10"
    World.all = nil
    assert_equal "caminho_da_fe", World.current.key
  end

  private
    def in_root
      Dir.mktmpdir do |dir|
        FileUtils.cp_r [ Rails.root.join("test/world"), Rails.root.join("test/world_next") ], dir
        yield Pathname(dir)
      end
    end

    def change(file)
      changed = yield(file.read)
      assert_not_equal file.read, changed
      file.write changed
    end
end
