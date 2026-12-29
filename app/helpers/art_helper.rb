module ArtHelper
  ROOT = Rails.root.join("app/assets/images/art")

  def art_tag(kind, key, label:, size: nil, **options)
    if art_path_for(kind, key).exist?
      image_tag "art/#{kind}/#{key}.svg", alt: label, role: ("img" if label.present?), width: size, height: size, **options
    else
      raise ArgumentError, "arte não existe: art/#{kind}/#{key}.svg"
    end
  end

  # Só os traços da arte, para desenhar dentro de um svg da página, com a cor dele.
  def art_strokes(kind, key)
    art_path_for(kind, key).read[%r{<svg[^>]*>(.*)</svg>}m, 1]&.html_safe ||
      raise(ArgumentError, "arte sem traços: art/#{kind}/#{key}.svg")
  end

  def art_path_for(kind, key)
    ROOT.join(kind.to_s, "#{key}.svg")
  end
end
