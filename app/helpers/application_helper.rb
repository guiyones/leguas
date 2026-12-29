module ApplicationHelper
  # A seta amarela do Caminho, num quadro de 48 por 34.
  ARROW = "M2 15 C10 12 20 13 31 13 C27 9 23 6 20 3 L25 0 C32 5 39 11 46 17 C39 23 33 29 26 34 L21 30 C25 27 28 24 31 21 C20 21 10 22 3 22Z"

  def arrow_path(**options) = tag.path(d: ARROW, **options)

  # O ponto de "1.663 m" não termina a frase: ela acaba no ponto seguido de espaço.
  def first_sentence(text) = text[/\A.+?[.!?](?=\s|\z)/m] || text
end
