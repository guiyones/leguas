module CelebrationsHelper
  NUMBERS = %w[ zero um dois três quatro cinco seis sete oito nove dez ].freeze

  # "Três conquistas de uma vez"
  def celebration_title(count) = "#{achievements_count(count).upcase_first} de uma vez"

  # Embaixo do certificado: "Mais duas conquistas"
  def more_achievements(count) = "Mais #{achievements_count(count)}"

  # "Da caminhada de 20 de fevereiro", "Das caminhadas de 20 e 21 de fevereiro" ou "De 5 a 21 de fevereiro"
  def celebration_dates(dates)
    first, *others = dates.uniq.sort

    case others.size
    when 0 then "Da caminhada de #{long_day(first)}"
    when 1 then "Das caminhadas de #{long_pair(first, others.last)}"
    else "De #{long_span(first, others.last)}"
    end
  end

  # "Seis dias a pé"
  def days_on_foot(count) = "#{number_in_words(count).upcase_first} #{count == 1 ? "dia" : "dias"} a pé"

  private
    def achievements_count(count)
      number = { 1 => "uma", 2 => "duas" }.fetch(count) { number_in_words(count) }
      "#{number} #{count == 1 ? "conquista" : "conquistas"}"
    end

    def number_in_words(number) = NUMBERS.fetch(number, number.to_s)
end
