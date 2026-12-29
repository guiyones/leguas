require "test_helper"

class WeeksHelperTest < ActionView::TestCase
  include DatesHelper

  test "datas da semana, de segunda a domingo" do
    weeks = test_world.phase("a2").weeks

    assert_equal "7/1 a 13/1", week_span(weeks.first)
    assert_equal "28/1 a 3/2", week_span(weeks.last)
  end

  test "título com o número da semana na região" do
    assert_equal [ "Semana 1 de 4", "Semana 4 de 4" ], test_world.phase("a2").weeks.values_at(0, 3).map { week_title(it) }
  end
end
