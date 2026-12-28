require "test_helper"

class DashboardsHelperTest < ActionView::TestCase
  include WeeksHelper

  test "tempo curto, em minutos ou em horas e minutos" do
    assert_equal "58 min", short_duration(58 * 60 + 40)
    assert_equal "1h05", short_duration(65 * 60)
    assert_equal "2h00", short_duration(120 * 60)
  end

  test "altura da barra proporcional à maior" do
    assert_equal "height: 100%", bar_height(26, 26)
    assert_equal "height: 38%", bar_height(10, 26)
  end

  test "dia da semana abreviado com a data" do
    assert_equal "seg 3/5", short_day(Date.new(2027, 5, 3))
    assert_equal "sáb 9/1", short_day(Date.new(2027, 1, 9))
  end
end
