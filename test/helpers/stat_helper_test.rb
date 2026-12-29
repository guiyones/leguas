require "test_helper"

class StatHelperTest < ActionView::TestCase
  test "valor em destaque e a unidade ao lado, sem zeros sobrando" do
    html = Nokogiri::HTML(stat(BigDecimal("1.50"), unit: "km"))

    assert_equal "1,5", html.at(".stat__value").text
    assert_equal "1,5 km", html.at(".stat").text.squish
    assert_equal "5 km", Nokogiri::HTML(stat(BigDecimal("5.0"), unit: "km")).at(".stat").text.squish
  end
end
