module BossesHelper
  # Uma linha sobre o chefe da fase: quando aparece, o que falta para ele ou quando caiu.
  def boss_line(journey, phase)
    case journey.boss_status(phase)
    when :hidden then "O chefe desta fase aparece na semana #{phase.boss.week}, em #{day_and_month(phase.boss.appears_on)}"
    when :waiting then boss_wait_line(journey, phase)
    when :defeated then "Chefe vencido em #{day_and_month(journey.boss_defeated_on(phase))}"
    end
  end

  def boss_wait_line(journey, phase)
    if journey.boss_out_of_reach?(phase)
      "O chefe pede #{boss_feat(phase.boss)}; o sugerido para esta semana é #{suggested_feat(phase.boss, journey.long_walk_suggestion)}. Ele espera."
    else
      "Ele espera o tempo que for preciso."
    end
  end

  # O feito dos chefes medidos em km, para completar "O chefe pede …".
  def boss_feat(boss)
    case boss.kind
    when "distance" then "uma caminhada de #{format_km(boss.km)}"
    when "consecutive_days" then "#{format_km(boss.km)} em #{boss.days} dias seguidos"
    end
  end

  # O que a semana sugere, na medida do chefe: "10 km" ou "21 km, somando os dois dias".
  def suggested_feat(boss, suggestion)
    both_days = boss.kind == "consecutive_days" && suggestion.next_day_km.present?
    [ format_km(suggestion.km_for(boss)), ("somando os dois dias" if both_days) ].compact.join(", ")
  end
end
