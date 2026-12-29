module DatesHelper
  # "15 a 21 de fevereiro", "29 de março a 4 de abril" ou "26 de abril a 1º de maio"
  def long_span(first, last) = long_dates(first, last).join(" a ")

  # "20 e 21 de fevereiro" ou "28 de fevereiro e 1º de março"
  def long_pair(first, last) = long_dates(first, last).join(" e ")

  # "seg 3/5"
  def short_day(date) = "#{l(date, format: "%a")} #{day_and_month(date)}"

  # "sáb, 6/2"
  def weekday_and_date(date) = "#{l(date, format: "%a")}, #{day_and_month(date)}"

  # "segunda, 3 de maio"
  def weekday_and_day(date) = "#{weekday(date)}, #{long_day(date)}"

  # "segunda"
  def weekday(date) = l(date, format: "%A").delete_suffix("-feira")

  def day_and_month(date) = "#{date.day}/#{date.month}"

  # "1º de maio" ou "4 de abril"
  def long_day(date) = "#{ordinal_day(date)} de #{l(date, format: "%B")}"

  # "2 de maio de 2027"
  def full_day(date) = "#{long_day(date)} de #{date.year}"

  # "2 a 7 de maio de 2027"
  def full_span(first, last) = "#{long_span(first, last)} de #{last.year}"

  private
    # O mês só se repete quando muda.
    def long_dates(first, last)
      same_month = first.beginning_of_month == last.beginning_of_month
      [ same_month ? ordinal_day(first) : long_day(first), long_day(last) ]
    end

    def ordinal_day(date) = date.day == 1 ? "1º" : date.day.to_s
end
