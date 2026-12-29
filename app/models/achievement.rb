# O que faz festa, na ordem em que ela mostra: o certificado, os ensaios, as semanas e as cidades.
Achievement = Data.define(:key, :kind, :subject) do
  # Nil para as chaves que não fazem mais festa: as comemorações antigas delas ficam guardadas como estão.
  def self.find(key, world: World.current)
    kind, subject_key = key.to_s.split(":", 2)

    if subject = subject_for(kind, subject_key, world)
      new(key: key, kind: kind, subject: subject)
    end
  end

  def self.subject_for(kind, subject_key, world)
    case kind
    when "region" then world.trip if world.trip&.key == subject_key
    when "phase" then world.phase(subject_key).then { it if it&.boss? }
    when "week"
      phase_key, number = subject_key.to_s.split(":", 2)
      world.week(phase_key, number)
    when "landmark" then world.landmark(subject_key)
    end
  end

  def certificate? = kind == "region"

  # O certificado já traz os carimbos das cidades da viagem.
  def on_certificate?
    certificate? || (kind == "landmark" && subject.phase.region.trip?)
  end
end

Achievement::KINDS = %w[ region phase week landmark ].freeze
