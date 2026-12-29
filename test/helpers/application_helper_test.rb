require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "a primeira frase vai até o ponto final, sem parar no ponto do milhar" do
    assert_equal "O pico, a 1.820 m.", first_sentence("O pico, a 1.820 m. Depois desce.")
    assert_equal "Uma frase só.", first_sentence("Uma frase só.")
    assert_equal "Sem ponto", first_sentence("Sem ponto")
  end
end
