module BossesHelper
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
