require "test_helper"

# As telas com o conteúdo de verdade, nas datas que importam: antes do começo, no
# treino, na viagem e depois dela.
class RealWorldScreensTest < ActionDispatch::IntegrationTest
  DATES = [ "2026-12-28", "2027-01-20", "2027-05-01", "2027-05-02", "2027-05-05", "2027-06-01" ].freeze
  SCREENS = %i[ dashboard phase map journal trophies menu walks ].freeze

  setup { @user = users(:viajante) }

  DATES.each do |date|
    test "as telas abrem em #{date} para quem acabou de chegar" do
      open_all_screens on: date
    end

    test "as telas abrem em #{date} para quem vem do Vento Austral" do
      walk_on @user, 12, on: Date.new(2026, 12, 20)
      walk_on @user, 8, on: Date.new(2026, 11, 2)
      @user.celebrations.create!(key: "phase:primeiros_passos")

      open_all_screens on: date

      assert_select ".history-list li", 2
      assert @user.celebrations.exists?(key: "phase:primeiros_passos")
    end
  end

  test "as telas abrem com o mundo inteiro vencido" do
    travel_whole_world @user

    open_all_screens on: Date.current.iso8601

    get trophies_url
    assert_select "[data-testid=certificate]", 2
    assert_select "[data-insignia]", 10
  end

  test "toda comemoração do mundo abre" do
    travel_to Date.new(2027, 5, 2).noon           # os quatro chefes esperando
    sign_in @user
    assert_equal %w[ boss ], open_all_celebrations

    travel_whole_world @user
    2.times { walk_on @user, 5, on: Date.new(2027, 1, 6), minutes: 50 }   # fecham a semana 1
    assert_equal %w[ landmark phase region title week ], open_all_celebrations
  end

  test "o Mapa conta a história e as dicas de cada cidade do Caminho" do
    open_on Date.new(2027, 1, 6), map_url

    assert_select "[data-testid=map] details[name=place]", World.current.landmarks.size + 1
    assert_select "[data-place='Águas da Prata'] .place__story", text: /inaugurado aqui, em 2003/
    assert_select "[data-place=Andradas] .place__teaser", text: "Andradas já é Minas Gerais."
    assert_select "[data-place=Luminosa] dd", text: /Casa da Família/
    assert_select "[data-place=Paraisópolis] dd", text: /Verissimu's/
    assert_select "[data-place=Consolação] dd", text: /Noite de sábado/
    assert_select "[data-testid=map] dl", 7
    assert_select "[data-place=Consolação] .place__notes", text: "chegada na semana 17, largada em 2/5"
    assert_select "[data-place=Paraisópolis] .place__notes", text: "dom 2/5, 21 km"
    assert_select "[data-place=Luminosa] .place__notes", text: "seg 3/5, 24 km"
  end

  test "a Semana conta para a largada em Consolação e mostra a viagem de seis dias" do
    open_on Date.new(2027, 1, 6), root_url

    assert_select "[data-testid=departure]", text: "Faltam 116 dias para a largada"
    assert_select "[data-testid=weeks] [data-week]", 17
    assert_select "[data-trip] .sr-only", text: "Viagem, 2/5 a 7/5, 127 km"
    assert_select "[data-testid=profile] a", 17
    assert_select "[data-testid=profile] a[href=?]", map_path(place: "luminosa"), text: "Luminosa"
    assert_select "[data-testid=profile] text", text: "A viagem, de 2 a 7 de maio"
  end

  test "antes de 4/1 a Semana mostra a primeira semana e quando ela começa" do
    open_on Date.new(2026, 12, 28), root_url

    assert_select "[data-testid=week] h1", text: "Semana 1 de 17"
    assert_select "[data-testid=week] header p", text: "4 a 10 de janeiro. A semana começa em 4/1."
    assert_select "[data-testid=next-stop]", text: /Andradas\s+Faltam 96,9 km\s+Andradas já é Minas Gerais\.\s*\z/
    assert_select "[data-testid=rehearsals] li", text: /Próximo ensaio\s+Semana 3, a partir de 18\/1: 12 km numa caminhada\./
  end

  # O caso do mockup semana.html.
  test "com o treino atrasado, a semana 7 reduz a longa, e o ensaio espera" do
    walk_on @user, 11.5, on: Date.new(2027, 2, 6)
    open_on Date.new(2027, 2, 15), root_url

    assert_select "[data-testid=week] header p", text: "15 a 21 de fevereiro. Faltam três itens para o carimbo da semana."
    assert_select "[data-testid=challenges] li", 3
    assert_select "[data-testid=challenges] li", text: /Caminhada longa de 13 km\s+O plano pede 16 km\. Reduzida pela sua mais longa do mês, de 11,5 km\.\s+sábado, 20\/2/
    assert_select "[data-testid=challenges] li", text: /No dia seguinte, 6,5 km\s+domingo, 21\/2/
    assert_equal [ "Ensaio desta semana 16 km numa caminhada. O sugerido para você é 13 km. Ele espera.",
      "Ensaio da semana 3 12 km numa caminhada. Ainda dá para cumprir, sem prazo." ],
      css_select("[data-testid=rehearsals] li").map { |item| item.css("h3, p").map(&:text).join(" ").squish }
  end

  test "na viagem a Semana mostra o dia, sem o que cumprir" do
    walk_on @user, 21, on: Date.new(2027, 5, 2)
    walk_on @user, 24, on: Date.new(2027, 5, 3)
    open_on Date.new(2027, 5, 4), root_url

    assert_select "[data-testid=week] h1", text: "Dia da Serra"
    assert_select "[data-testid=challenges]", 0
    assert_select "[data-testid=next-stop]", text: /Campista\s+Faltam 20 km/
    assert_select "[data-trip][aria-current=step]"
  end

  test "com o treino incompleto o perfil pinta os dois trechos andados, o da viagem em azul" do
    walk_on @user, 12, on: Date.new(2027, 1, 9)
    walk_on @user, 21, on: Date.new(2027, 5, 2)
    open_on Date.new(2027, 5, 3), root_url

    assert_select ".route-profile__line", 2
    assert_select ".route-profile__walked", 2
    assert_select ".route-profile__walked--trip", 1
    assert_select ".route-profile__stop--passed", 2
  end

  test "o perfil diz por escrito as cidades já alcançadas" do
    walk_on @user, 97, on: Date.new(2027, 1, 5)
    open_on Date.new(2027, 1, 6), root_url

    assert_equal [ "Andradas, já alcançada" ], css_select("[data-testid=profile] a[aria-label]").map { it["aria-label"] }
    assert_select "[data-testid=profile] a[aria-label]", text: "Andradas"
  end

  test "com o treino completo antes da largada a placa diz quando a viagem começa" do
    52.times { walk_on @user, 10, on: Date.new(2027, 1, 4) + it }

    open_on Date.new(2027, 4, 28), root_url
    assert_select "[data-testid=next-stop]", text: /Próxima parada\s+Paraisópolis\s+A viagem começa em 2\/5/
    assert_select "[data-testid=next-stop]", text: /Falta/, count: 0

    open_on Date.new(2027, 5, 2), root_url
    assert_select "[data-testid=next-stop]", text: /Paraisópolis\s+Faltam 21 km/
    assert_select "[data-testid=next-stop]", text: /A viagem começa/, count: 0
  end

  test "a Semana não usa palavra de jogo numa semana comum, numa de ensaio nem na viagem" do
    [ Date.new(2027, 1, 6), Date.new(2027, 2, 15), Date.new(2027, 5, 4) ].each do |date|
      open_on date, root_url

      assert_response :success
      words = [ css_select("body").text, *css_select("[aria-label]").map { it["aria-label"] }, *css_select("[title]").map { it["title"] } ].join(" ")
      assert_no_match(/\bchefe|\bfase|viajante|missão|\bXP\b|nível/i, words, date)
    end
  end

  test "o quadro dos dias mostra a viagem inteira enquanto ela dura" do
    sign_in @user

    %w[ 2027-05-02 2027-05-05 2027-05-07 ].each do |date|
      assert_days "Os dias da viagem", "2027-05-02".."2027-05-07", on: date
    end
  end

  test "no treino e depois da viagem o quadro dos dias vai de segunda a domingo" do
    sign_in @user

    assert_days "Os dias da semana 1", "2027-01-04".."2027-01-10", on: "2026-12-28"
    assert_days "Os dias desta semana", "2027-04-26".."2027-05-02", on: "2027-05-01"
    assert_days "Os dias desta semana", "2027-05-03".."2027-05-09", on: "2027-05-08"
  end

  test "antes de 4/1 a Fase mostra a semana 1, e a caminhada de hoje só entra no histórico" do
    travel_to Date.new(2026, 12, 28).noon
    sign_in @user
    post walks_url, params: { walk: { km: "5", walked_on: "2026-12-28" } }

    get phase_url
    assert_select "[data-testid=hud]", text: /\b0 XP/
    assert_select "[data-testid=phase]", text: %r{0 / 30 km no mapa}
    assert_select "[data-testid=challenges]" do
      assert_select ".eyebrow", text: "Semana 1 de 17 · 4/1 a 10/1 · começa em 4/1"
      assert_select "li", text: /Longa de 10 km/
      assert_select "li", text: /2 caminhadas de 45 min/
      assert_select ".caption", text: "Mochila: 2–3 kg"
    end

    get walks_url
    assert_select ".history-list li", 1
  end

  private
    def open_on(date, url)
      travel_to date.noon
      sign_in @user
      celebrate_all @user
      get url
    end

    def assert_days(title, dates, on:)
      travel_to Date.parse(on).noon
      celebrate_all @user
      get root_url

      assert_select "#days-title", text: title
      assert_equal (Date.parse(dates.begin)..Date.parse(dates.end)).map(&:iso8601), css_select("[data-testid=days] [data-day]").map { it["data-day"] }, on
    end

    def open_all_celebrations
      kinds = []

      while key = @user.reload.next_celebration_key
        get celebration_url
        assert_response :success, key
        kinds << key.split(":").first
        @user.celebrate key
      end

      kinds.uniq.sort
    end

    def open_all_screens(on:)
      travel_to Date.parse(on).noon
      sign_in @user
      celebrate_all @user

      SCREENS.each do |screen|
        get url_for([ screen ])
        assert_response :success, "#{screen} em #{on}"
        assert_no_match(/austral|três torres|patagônia/i, css_select("body").text, "#{screen} em #{on}")
      end
    end
end
