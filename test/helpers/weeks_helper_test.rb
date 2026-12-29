require "test_helper"

class WeeksHelperTest < ActionView::TestCase
  test "datas da semana, de segunda a domingo" do
    weeks = test_world.phase("a2").weeks

    assert_equal "7/1 a 13/1", week_span(weeks.first)
    assert_equal "28/1 a 3/2", week_span(weeks.last)
  end

  test "datas por extenso, dentro do mês e de um mês para o outro" do
    assert_equal "15 a 21 de fevereiro", long_span(Date.new(2027, 2, 15), Date.new(2027, 2, 21))
    assert_equal "29 de março a 4 de abril", long_span(Date.new(2027, 3, 29), Date.new(2027, 4, 4))
  end

  test "por extenso, o dia 1 é primeiro" do
    assert_equal "26 de abril a 1º de maio", long_span(Date.new(2027, 4, 26), Date.new(2027, 5, 1))
    assert_equal "1º a 7 de março", long_span(Date.new(2027, 3, 1), Date.new(2027, 3, 7))
    assert_equal "1/5", day_and_month(Date.new(2027, 5, 1))
  end

  test "dia da semana abreviado com a data" do
    assert_equal "seg 3/5", short_day(Date.new(2027, 5, 3))
    assert_equal "sáb 9/1", short_day(Date.new(2027, 1, 9))
  end

  test "cabeçalho com o número na região e as datas" do
    travel_to Date.new(2030, 1, 30)
    weeks = test_world.phase("a2").weeks

    assert_equal "Semana 1 de 4 · 7/1 a 13/1", week_heading(weeks.first)
    assert_equal "Semana 4 de 4 · 28/1 a 3/2 · alívio", week_heading(weeks.last)
  end

  test "cabeçalho de semana que ainda não começou diz quando começa" do
    week = test_world.phase("a2").weeks.first

    travel_to Date.new(2030, 1, 6)
    assert_equal "Semana 1 de 4 · 7/1 a 13/1 · começa em 7/1", week_heading(week)

    travel_to Date.new(2030, 1, 7)
    assert_equal "Semana 1 de 4 · 7/1 a 13/1", week_heading(week)
  end
end
