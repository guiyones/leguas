require "test_helper"

class StampsHelperTest < ActionView::TestCase
  include ArtHelper, DatesHelper

  setup { @landmarks = World.current.landmarks }

  test "a cor do carimbo se alterna pela posição da cidade na rota" do
    assert_equal %w[ wine forest stamp wine ], @landmarks.first(4).map { stamp_color(it) }
    assert_equal "wine", stamp_color(@landmarks.last)
  end

  test "a inclinação é a do desenho aprovado" do
    assert_equal [ -9, 6, -4, 3, -6, 9, -3, 5, -7, 4, -5, 8, -4, 6, -8, 3 ], @landmarks.map { stamp_tilt(it) }
  end

  test "o carimbo tem o nome em cima, a data embaixo e o desenho da cidade" do
    stamp = stamp_of("serra_dos_lima")

    assert_equal [ "Serra dos Lima", "1 fev 2027" ], stamp.css("textPath").map(&:text)
    assert_includes stamp.to_s, "M-20 11L-6 -11L2 1L8 -7L20 11Z"
    assert_empty stamp.css("svg svg")
  end

  test "só o nome comprido usa a letra menor" do
    long = @landmarks.select { stamp_of(it.key).at(".stamp__name--long") }

    assert_equal %w[ serra_dos_lima campos_do_jordao ], long.map(&:key)
  end

  test "cada carimbo tem as suas curvas, apontadas pelos textos dele" do
    stamps = @landmarks.map { stamp_of(it.key) }
    ids = stamps.flat_map { it.css("[id]").map { |path| path["id"] } }

    assert_equal 32, ids.uniq.size
    stamps.each { |stamp| assert_equal stamp.css("[id]").map { "##{it["id"]}" }, stamp.css("textPath").map { it["href"] } }
  end

  private
    def stamp_of(key)
      Nokogiri::HTML5.fragment(render("shared/stamp", landmark: World.current.landmark(key), date: Date.new(2027, 2, 1))).at("svg")
    end
end
