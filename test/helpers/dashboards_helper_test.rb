require "test_helper"

class DashboardsHelperTest < ActionView::TestCase
  include WeeksHelper

  test "dia da semana abreviado com a data" do
    assert_equal "seg 3/5", short_day(Date.new(2027, 5, 3))
    assert_equal "sáb 9/1", short_day(Date.new(2027, 1, 9))
  end
end
