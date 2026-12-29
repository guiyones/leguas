require "test_helper"

class DashboardsHelperTest < ActionView::TestCase
  test "um item só: o anel é um arco quase inteiro, pelo lado maior" do
    assert_equal [ "M39.7 6.1A31 31 0 1 1 34.3 6.1" ], week_ring_arcs(1)
  end

  test "três e quatro itens: um arco para cada, do alto e no sentido do relógio" do
    assert_equal [ "M39.7 6.1A31 31 0 0 1 65.1 50.1", "M62.4 54.8A31 31 0 0 1 11.6 54.8", "M8.9 50.1A31 31 0 0 1 34.3 6.1" ], week_ring_arcs(3)
    assert_equal [ "M39.7 6.1A31 31 0 0 1 67.9 34.3", "M67.9 39.7A31 31 0 0 1 39.7 67.9", "M34.3 67.9A31 31 0 0 1 6.1 39.7", "M6.1 34.3A31 31 0 0 1 34.3 6.1" ], week_ring_arcs(4)
  end
end
