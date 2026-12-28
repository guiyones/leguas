module BossesHelper
  # O feito dos chefes medidos em km, para completar "O chefe pede …".
  def boss_feat(boss)
    case boss.kind
    when "distance" then "uma caminhada de #{format_km(boss.km)}"
    when "consecutive_days" then "#{format_km(boss.km)} em #{boss.days} dias seguidos"
    end
  end
end
