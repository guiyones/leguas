require "test_helper"

class DatesHelperTest < ActionView::TestCase
  test "datas por extenso, dentro do mês e de um mês para o outro" do
    assert_equal "15 a 21 de fevereiro", long_span(Date.new(2027, 2, 15), Date.new(2027, 2, 21))
    assert_equal "29 de março a 4 de abril", long_span(Date.new(2027, 3, 29), Date.new(2027, 4, 4))
  end

  test "por extenso, o dia 1 é primeiro" do
    assert_equal "26 de abril a 1º de maio", long_span(Date.new(2027, 4, 26), Date.new(2027, 5, 1))
    assert_equal "1º a 7 de março", long_span(Date.new(2027, 3, 1), Date.new(2027, 3, 7))
    assert_equal "1/5", day_and_month(Date.new(2027, 5, 1))
  end

  test "dois dias por extenso, no mesmo mês e em meses diferentes" do
    assert_equal "20 e 21 de fevereiro", long_pair(Date.new(2027, 2, 20), Date.new(2027, 2, 21))
    assert_equal "28 de fevereiro e 1º de março", long_pair(Date.new(2027, 2, 28), Date.new(2027, 3, 1))
  end

  test "dia da semana abreviado com a data" do
    assert_equal "seg 3/5", short_day(Date.new(2027, 5, 3))
    assert_equal "sáb 9/1", short_day(Date.new(2027, 1, 9))
  end

  test "dia da semana sozinho e com a data por extenso" do
    assert_equal "segunda", weekday(Date.new(2027, 5, 3))
    assert_equal "sábado", weekday(Date.new(2027, 5, 1))
    assert_equal "sábado, 1º de maio", weekday_and_day(Date.new(2027, 5, 1))
  end
end
