require "test_helper"

class CelebrationsHelperTest < ActionView::TestCase
  include DatesHelper

  test "o título conta as conquistas por extenso até dez" do
    assert_equal "Duas conquistas de uma vez", celebration_title(2)
    assert_equal "Três conquistas de uma vez", celebration_title(3)
    assert_equal "Dez conquistas de uma vez", celebration_title(10)
    assert_equal "11 conquistas de uma vez", celebration_title(11)
  end

  test "as datas são as das caminhadas que renderam as conquistas" do
    fifth, twentieth, twenty_first = [ 5, 20, 21 ].map { Date.new(2027, 2, it) }

    assert_equal "Da caminhada de 20 de fevereiro", celebration_dates([ twentieth, twentieth ])
    assert_equal "Das caminhadas de 20 e 21 de fevereiro", celebration_dates([ twenty_first, twentieth, twentieth ])
    assert_equal "De 5 a 21 de fevereiro", celebration_dates([ twentieth, fifth, twenty_first ])
  end

  test "o que vem embaixo do certificado" do
    assert_equal "Mais uma conquista", more_achievements(1)
    assert_equal "Mais duas conquistas", more_achievements(2)
  end

  test "os dias da viagem por extenso" do
    assert_equal "Um dia a pé", days_on_foot(1)
    assert_equal "Dois dias a pé", days_on_foot(2)
    assert_equal "Seis dias a pé", days_on_foot(6)
    assert_equal "12 dias a pé", days_on_foot(12)
  end
end
