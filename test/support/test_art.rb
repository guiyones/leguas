# As chaves do mundo de teste têm a arte delas em test/assets/art, para as telas
# abrirem nele sem depender da arte do mundo real.
module TestArt
  ROOT = Rails.root.join("test/assets/art")

  def art_path_for(kind, key)
    test_art = ROOT.join(kind.to_s, "#{key}.svg")
    test_art.exist? ? test_art : super
  end
end

ArtHelper.prepend TestArt
