require "test_helper"

class ArtHelperTest < ActionView::TestCase
  test "renderiza svg com rótulo" do
    img = Nokogiri::HTML(art_tag(:rehearsals, :ate_andradas, label: "Divisa de Minas")).at("img")

    assert_equal "Divisa de Minas", img["alt"]
    assert_equal "img", img["role"]
    assert_match "art/rehearsals/ate_andradas", img["src"]
  end

  test "rótulo vazio é decorativo" do
    img = Nokogiri::HTML(art_tag(:rehearsals, :ate_andradas, label: "")).at("img")

    assert_equal "", img["alt"]
    assert_nil img["role"]
  end

  test "arte não depende de fonte" do
    Dir[ArtHelper::ROOT.join("**/*.svg")].each do |file|
      assert_no_match(/<text/, File.read(file), "#{file} usa texto")
    end
  end

  test "tamanho vira largura e altura" do
    img = Nokogiri::HTML(art_tag(:rehearsals, :ate_andradas, label: "Divisa de Minas", size: 44)).at("img")

    assert_equal "44", img["width"]
    assert_equal "44", img["height"]
  end

  test "chave sem arquivo levanta erro" do
    assert_raises(ArgumentError) { art_tag(:rehearsals, :dragao, label: "?") }
  end

  test "arte sem traços levanta erro com o caminho dela" do
    Tempfile.create do |file|
      stub_art_path file.path

      error = assert_raises(ArgumentError) { art_strokes(:stamps, :vazio) }
      assert_equal "arte sem traços: art/stamps/vazio.svg", error.message
    end
  end

  private
    def stub_art_path(path)
      define_singleton_method(:art_path_for) { |_kind, _key| Pathname(path) }
    end
end
