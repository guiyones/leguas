require "test_helper"

class WeeksHelperTest < ActionView::TestCase
  test "datas da semana, de segunda a domingo" do
    weeks = test_world.phase("a2").weeks

    assert_equal "7/1 a 13/1", week_span(weeks.first)
    assert_equal "28/1 a 3/2", week_span(weeks.last)
  end
end
