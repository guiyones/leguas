module RehearsalsHelper
  # O carimbo da semana e o ensaio dela, juntos num símbolo só.
  def week_symbol(journey, week)
    completed = journey.completed_weeks.include?(week)
    rehearsed = week.boss? && journey.boss_defeated_on(week.phase).present?

    if !week.boss?
      completed ? :stamped : :plain
    elsif completed
      rehearsed ? :rehearsal_done : :rehearsal_waiting
    else
      rehearsed ? :rehearsal_only : :rehearsal
    end
  end

  # O carimbo da semana saiu, com ou sem o ensaio.
  def week_stamped?(symbol) = symbol.in?(%i[ stamped rehearsal_waiting rehearsal_done ])

  # O ensaio do trecho atual e, depois dele, os dos trechos que já passaram. Na viagem não se
  # pede mais nenhum: os que faltam ficam só na fila das semanas.
  def rehearsals(journey)
    if journey.current_region.trip?
      []
    else
      [ *(journey.current_phase if journey.current_phase.boss?), *journey.bosses_left_behind ]
    end
  end

  def rehearsal_title(journey, phase)
    week = phase.boss.week

    if journey.boss_status(phase) == :hidden
      "Próximo ensaio"
    elsif week && week == journey.current_week&.region_number
      "Ensaio desta semana"
    else
      [ "Ensaio", ("da semana #{week}" if week) ].compact.join(" ")
    end
  end

  # O que o ensaio pede e se dá para fazer agora. Acima do sugerido da semana, ele só espera.
  def rehearsal_line(journey, phase)
    boss = phase.boss
    feat = rehearsal_feat(boss)

    if journey.boss_defeated_on(phase)
      "Cumprido em #{day_and_month(journey.boss_defeated_on(phase))}."
    elsif journey.boss_status(phase) == :hidden
      "Semana #{boss.week}, a partir de #{day_and_month(boss.appears_on)}: #{feat}."
    elsif journey.boss_out_of_reach?(phase)
      "#{feat}. O sugerido para você é #{format_km(journey.long_walk_suggestion.km_for(boss))}. Ele espera."
    elsif journey.bosses_left_behind.include?(phase)
      "#{feat}. Ainda dá para cumprir, sem prazo."
    else
      "#{feat}."
    end
  end

  private
    def rehearsal_feat(boss)
      if boss.kind == "distance"
        "#{format_km(boss.km)} numa caminhada"
      else
        boss.description.delete_suffix(".")
      end
    end
end
