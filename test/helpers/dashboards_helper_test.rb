require "test_helper"

class DashboardsHelperTest < ActionView::TestCase
  include WeeksHelper

  test "altura da barra proporcional à maior" do
    assert_equal "height: 100%", bar_height(26, 26)
    assert_equal "height: 38%", bar_height(10, 26)
  end

  test "dia da semana abreviado com a data" do
    assert_equal "seg 3/5", short_day(Date.new(2027, 5, 3))
    assert_equal "sáb 9/1", short_day(Date.new(2027, 1, 9))
  end

  test "a primeira frase vai até o ponto final, sem parar no ponto do milhar" do
    assert_equal "O pico, a 1.820 m.", first_sentence("O pico, a 1.820 m. Depois desce.")
    assert_equal "Uma frase só.", first_sentence("Uma frase só.")
    assert_equal "Sem ponto", first_sentence("Sem ponto")
  end
end
