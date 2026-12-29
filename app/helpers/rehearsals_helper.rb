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

  def rehearsal_title(journey, phase)
    if journey.boss_status(phase) == :hidden
      "Próximo ensaio"
    elsif phase.boss.week && phase.boss.week == journey.current_week&.region_number
      "Ensaio desta semana"
    else
      rehearsal_name(phase)
    end
  end

  # "Ensaio da semana 7"
  def rehearsal_name(phase)
    [ "Ensaio", ("da semana #{phase.boss.week}" if phase.boss.week) ].compact.join(" ")
  end

  # No Caminho, onde cada ensaio já vem com o nome da semana dele.
  def stretch_rehearsal_line(journey, phase)
    if journey.boss_defeated_on(phase)
      "#{rehearsal_feat(phase)}. #{rehearsal_line(journey, phase)}"
    elsif journey.boss_status(phase) == :hidden
      "#{rehearsal_feat(phase)}, a partir de #{day_and_month(phase.boss.appears_on)}."
    else
      rehearsal_line(journey, phase)
    end
  end

  # O que o ensaio pede e se dá para fazer agora. Acima do sugerido da semana, ele só espera.
  # Na viagem ele não é mais pedido: a linha só diz o que ele era.
  def rehearsal_line(journey, phase)
    boss = phase.boss
    feat = rehearsal_feat(phase)

    if journey.boss_defeated_on(phase)
      "Cumprido em #{day_and_month(journey.boss_defeated_on(phase))}."
    elsif journey.boss_status(phase) == :hidden
      "Semana #{boss.week}, a partir de #{day_and_month(boss.appears_on)}: #{feat}."
    elsif journey.boss_out_of_reach?(phase)
      "#{feat}. O sugerido para você é #{format_km(journey.long_walk_suggestion.km_for(boss))}. Ele espera."
    elsif phase != journey.current_phase && journey.rehearsals.include?(phase)
      "#{feat}. Ainda dá para cumprir, sem prazo."
    else
      "#{feat}."
    end
  end

  private
    # "12 km numa caminhada"
    def rehearsal_feat(phase) = phase.boss.description.delete_suffix(".")
end
