# A linha do Léguas que vai no fim da descrição da atividade no Strava.
class Strava::GameLine
  PREFIX = "🥾 Léguas"

  # Troca a linha do Léguas que já existe na descrição, ou acrescenta ao fim.
  def self.merge(description, line)
    return line if description.blank?

    lines = description.lines(chomp: true)
    if (index = lines.index { it.start_with?(PREFIX) })
      lines[index] = line
      lines.join("\n")
    else
      "#{description.rstrip}\n\n#{line}"
    end
  end

  ARTICLES = { "A " => "na", "O " => "no", "As " => "nas", "Os " => "nos" }

  # "A Trilha" vira "na Trilha"; sem artigo, "em Serra Alta".
  def self.in_region(name)
    article, preposition = ARTICLES.find { |article, _| name.start_with?(article) }
    article ? "#{preposition} #{name.delete_prefix(article)}" : "em #{name}"
  end

  def initialize(walk:, keys_before:, journey:)
    @walk = walk
    @keys_before = keys_before
    @journey = journey
  end

  def to_s
    [ summary, *conquests ].join(" · ")
  end

  private
    def summary
      "#{PREFIX} · +#{km} km #{self.class.in_region(@journey.current_region.name)} · Fase #{@journey.current_phase.number}, km #{@journey.km_in_phase.floor}"
    end

    def km
      @walk.km.to_d.round(1).to_s("F").delete_suffix(".0").tr(".", ",")
    end

    def new_keys
      @new_keys ||= @journey.achievement_keys - @keys_before
    end

    def conquests
      landmarks + bosses("boss", "Chefe à vista") + bosses("phase", "Chefe derrotado") + titles
    end

    def landmarks
      golden = new_keys.filter_map { Achievement.find(it).subject.landmark&.key if it.start_with?("week:") }
      achievements("landmark").map do |achievement|
        "Carimbo#{" dourado" if golden.include?(achievement.subject.key)} #{achievement.subject.name}"
      end
    end

    def bosses(kind, label)
      achievements(kind).filter_map { "#{label}: #{it.subject.boss.name}" if it.subject.boss? }
    end

    def titles
      achievements("title").map { "Novo título: #{it.subject.name}" }
    end

    def achievements(kind)
      new_keys.select { it.start_with?("#{kind}:") }.filter_map { Achievement.find(it) }
    end
end
