require "test_helper"

# As telas com o conteúdo de verdade, nas datas que importam: antes do começo, no
# treino, na viagem e depois dela.
class RealWorldScreensTest < ActionDispatch::IntegrationTest
  DATES = [ "2026-12-28", "2027-01-20", "2027-05-01", "2027-05-02", "2027-05-05", "2027-06-01" ].freeze
  SCREENS = %i[ dashboard map credential walks ].freeze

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

      get walks_url(others: 1)
      assert_equal [ "dom, 20/12/2026", "seg, 2/11/2026" ], css_select(".walk__day").map(&:text)
      assert @user.celebrations.exists?(key: "phase:primeiros_passos")
    end
  end

  test "as telas abrem com o mundo inteiro vencido" do
    travel_whole_world @user

    open_all_screens on: Date.current.iso8601

    get credential_url
    assert_select ".credential .stamp", 16
    assert_select "[data-rehearsal][data-done=true]", 4
    assert_equal 32, css_select(".stamp [id]").map { it["id"] }.uniq.size

    get credential_certificate_url
    assert_select "[data-testid=certificate] .stamp", 6
    assert_select "[data-testid=certificate]", text: /caminhou de Consolação a Aparecida pelo Caminho da Fé,\s+de 2 a 7 de maio de 2027\./
  end

  test "a Credencial vazia mostra os 16 lugares, a largada e os quatro ensaios" do
    open_on Date.new(2026, 12, 29), credential_url

    assert_equal [ "Rota Caminho da Fé", "Largada 2 de maio de 2027", "Carimbos 0 de 16", "Caminhados 0 km" ],
      css_select("[data-testid=cover] dl div").map { it.text.squish }
    assert_equal [ "O treino, até Consolação", "A viagem, até Aparecida" ], css_select(".credential__page h2").map(&:text)
    assert_equal [ 10, 6 ], css_select(".credential__page").map { it.css("[data-reached=false]").size }
    assert_select "[data-landmark=andradas]", text: /Andradas\s+km 30, ainda sem carimbo/
    assert_select "[data-landmark=aparecida]", text: /Aparecida\s+sex, 7\/5, ainda sem carimbo/
    assert_select ".stamp", 0
    assert_equal [ "3 Ensaio de 12 km A partir de 18/1.", "7 Ensaio de 16 km A partir de 15/2.",
      "11 Ensaio de 21 km A partir de 15/3.", "15 Ensaio de 28 km A partir de 12/4." ], css_select("[data-rehearsal]").map { it.text.squish }
  end

  test "a Credencial no meio do treino tem os carimbos das cidades alcançadas e as insígnias dos ensaios" do
    walk_on @user, 97, on: Date.new(2027, 1, 23)
    walk_on @user, 16, on: Date.new(2027, 2, 20)
    open_on Date.new(2027, 2, 22), credential_url

    assert_equal [ "Carimbo de Andradas, em 23 jan 2027" ], css_select(".stamp").map { it["aria-label"] }
    assert_select "[data-testid=cover]", text: /1 de 16\s+Caminhados\s+113 km/
    assert_equal [ "Divisa de Minas Ensaio de 12 km. Cumprido em 23/1.", "Bota Amaciada Ensaio de 16 km. Cumprido em 20/2." ],
      css_select("[data-done=true]").map { it.text.squish }
  end

  test "cada comemoração do mundo abre sozinha, sem palavra de jogo" do
    travel_whole_world @user
    2.times { walk_on @user, 5, on: Date.new(2027, 1, 6), minutes: 50 }   # fecham a semana 1
    sign_in @user
    keys = @user.reload.pending_achievements.map(&:key)
    assert_equal({ "region" => 1, "phase" => 4, "week" => 1, "landmark" => 16 }, keys.map { it.split(":").first }.tally)
    assert_equal Achievement::KINDS.sort, keys.map { it.split(":").first }.uniq.sort
    assert @user.pending_achievements.all? { @user.journey.achieved_on(it) }, "conquista sem data"

    keys.each do |key|
      @user.celebrations.delete_all
      celebrate_all @user, except: key
      get celebration_url

      assert_response :success, key
      assert_select "h1", { count: 1, text: /\S/ }, key
      assert_plain_words key
    end
  end

  test "a festa de Andradas tem o carimbo, a história e o perfil andado" do
    walk_on @user, 4, on: Date.new(2027, 1, 7)
    walk_on @user, 9, on: Date.new(2027, 1, 9)
    walk_on @user, 9, on: Date.new(2027, 1, 16)
    walk_on @user, 75, on: Date.new(2027, 2, 6)
    open_celebration Date.new(2027, 2, 6), except: "landmark:andradas"

    assert_select "h1", text: "Você chegou a Andradas"
    assert_select "p", text: "Carimbo novo, em 6 de fevereiro"
    assert_select "p", text: /\AAndradas já é Minas Gerais\..*decolam parapentes\.\z/
    assert_select ".stamp[aria-label=?]", "Carimbo de Andradas, em 6 fev 2027"
    assert_select ".celebration-profile__walked", 1
    assert_select ".celebration-profile a, .celebration-profile text", 0
  end

  test "o título da chegada pede a crase do nome da cidade" do
    walk_on @user, 230, on: Date.new(2027, 2, 6)
    travel_to Date.new(2027, 2, 6).noon
    sign_in @user

    { "serra_dos_lima" => "Você chegou à Serra dos Lima", "barra" => "Você chegou à Barra", "crisolia" => "Você chegou a Crisólia" }.each do |key, title|
      @user.celebrations.delete_all
      celebrate_all @user, except: "landmark:#{key}"
      get celebration_url

      assert_select "h1", text: title
    end
  end

  test "o carimbo da Barra e o da Serra dos Lima levam o artigo, na lista e para quem ouve a tela" do
    walk_on @user, 180, on: Date.new(2027, 2, 6)
    open_on Date.new(2027, 2, 8), walks_url
    assert_equal [ "Carimbo da Serra dos Lima", "Carimbo da Barra" ], css_select(".walk__stamp").map(&:text).grep(/Lima|Barra/)

    get credential_url
    assert_select ".stamp[aria-label^='Carimbo da Serra dos Lima, em ']", 1
    assert_select ".stamp[aria-label^='Carimbo da Barra, em ']", 1
  end

  test "o fim de semana da semana 7 dá uma festa só, com o ensaio, a semana e a cidade" do
    walk_on @user, 120, on: Date.new(2027, 2, 14)
    3.times { walk_on @user, 4, on: Date.new(2027, 2, 16) + it, minutes: 48 }
    celebrate_all @user
    walk_on @user, 16, on: Date.new(2027, 2, 20)
    walk_on @user, 8, on: Date.new(2027, 2, 21)
    open_celebration Date.new(2027, 2, 21), except: %w[ phase:ate_ouro_fino week:ate_ouro_fino:3 landmark:serra_dos_lima ]

    assert_select "h1", text: "Três conquistas de uma vez"
    assert_select "p", text: "Das caminhadas de 20 e 21 de fevereiro"
    assert_equal [ "Bota Amaciada Ensaio de 16 km cumprido em 20/2",
      "Semana 7 completa De 15 a 21 de fevereiro, com todos os itens feitos",
      "Serra dos Lima Carimbo da cidade, em 21/2" ], css_select(".achievements li").map { it.css("h2, p").map(&:text).join(" ").squish }
    assert_plain_words "semana 7"
  end

  test "a chegada mostra o certificado inteiro e, embaixo, só o que não está nele" do
    walk_trip
    walk_on @user, 520, on: Date.new(2027, 1, 4)
    open_celebration Date.new(2027, 5, 7), except: %w[ region:o_caminho landmark:pedrinhas landmark:aparecida phase:ate_consolacao ]

    assert_select "h1", text: "Você chegou ao Santuário de Aparecida"
    assert_select "[data-testid=certificate] .stamp", 6
    assert_select "p", text: /\ASeis dias a pé, de Consolação até aqui\.\s+A credencial está completa: 16 carimbos\.\z/
    assert_select ".celebration h2", text: "Mais uma conquista"
    assert_select ".achievements li", { count: 1, text: /Ensaio de 28 km cumprido em 6\/5/ }
    assert_equal %w[ region:o_caminho phase:ate_consolacao landmark:pedrinhas landmark:aparecida ], css_select("input[name='keys[]']").map { it["value"] }
  end

  test "a chegada de quem não completou o treino conta os carimbos que tem" do
    walk_on @user, 12, on: Date.new(2027, 1, 9)
    walk_trip
    open_celebration Date.new(2027, 5, 7), except: %w[ region:o_caminho landmark:aparecida ]

    assert_select "p", text: /6 de 16 carimbos na credencial\./
    assert_select "p", text: /completa/, count: 0
    assert_select ".achievements", 0
    assert_select ".celebration-profile__walked", 2
  end

  test "o Caminho abre na próxima parada, com a história dela inteira" do
    open_on Date.new(2027, 1, 6), map_url

    assert_select ".place h1", text: "Andradas"
    assert_select ".place", text: /km 30 no mapa\s+Andradas\s+Próxima parada\. Faltam 96,9 km\.\s+Andradas já é Minas Gerais\..*decolam parapentes\./m
    assert_select ".place section", 0
    assert_select "[data-testid=profile] a", 17
    assert_equal World.current.landmarks.map { map_path(place: it.key) }, css_select(".stretch li a").map { it["href"] }
  end

  test "o Caminho em Luminosa conta onde dormir, com a indicada primeiro, o apoio e o relevo" do
    open_on Date.new(2027, 1, 6), map_url(place: "luminosa")

    assert_select ".place", text: /Segunda, 3 de maio, 24 km\s+Luminosa\s+Distrito de Brazópolis/
    assert_equal [ "Onde dormir", "Apoio no trecho", "Relevo do dia" ], css_select(".place section h2").map(&:text)
    assert_select ".place section:first-of-type p:first-of-type", text: /\AA indicada: Pousada Panorâmica/
    assert_select ".place section:first-of-type p:last-of-type", text: /\AOutras opções: Casa da Família/
    assert_select ".place section", text: /Dona Garapa/
    assert_select ".place section", text: /659 m de subida/
  end

  test "o Caminho em Barra conta só a história, em Consolação também onde dormir, e na partida a dela" do
    open_on Date.new(2027, 1, 6), map_url(place: "barra")
    assert_select ".place", text: /km 52 no mapa\s+Barra\s+Do alto da serra/
    assert_select ".place section", 0

    get map_url(place: "consolacao")
    assert_equal [ "Onde dormir" ], css_select(".place section h2").map(&:text)
    assert_select ".place section p", text: /\ANoite de sábado/

    get map_url(place: "start")
    assert_select ".place", text: /A partida\s+Águas da Prata\s+Em 1876.*inaugurado aqui, em 2003/m
    assert_select ".place section", 0
  end

  test "o Caminho mostra os quatro trechos do treino e os seis dias da viagem" do
    walk_on @user, 97, on: Date.new(2027, 1, 23)
    open_on Date.new(2027, 2, 10), map_url

    assert_equal [ "Até Andradas", "Até Ouro Fino", "Até Tocos do Moji", "Até Consolação", "A viagem, até Aparecida" ], css_select(".stretch h2").map(&:text)
    assert_equal %w[ walked current ahead ahead trip ], css_select(".stretch").map { it["data-state"] }
    assert_equal [ "Semanas 1 a 4", "Semanas 5 a 8, semana 6 agora", "Semanas 9 a 12", "Semanas 13 a 17", "De 2 a 7 de maio, 127 km a pé" ],
      css_select(".stretch__period").map { it.text.strip }
    assert_select ".stretch", text: /Descidas e os primeiros dias seguidos/
    assert_select ".stretch li", text: /Andradas\s+carimbada/
    assert_select ".stretch li", text: /Consolação\s+km 161/
    assert_equal [ "Paraisópolis dom 2/5, 21 km", "Luminosa seg 3/5, 24 km", "Campista ter 4/5, 20 km",
      "Campos do Jordão qua 5/5, 14 km", "Pedrinhas qui 6/5, 28 km", "Aparecida sex 7/5, 20 km" ], css_select(".stretch[data-state=trip] li").map { it.text.squish }
    assert_equal [ "Ensaio da semana 3 12 km numa caminhada. Cumprido em 23/1.", "Ensaio da semana 7 16 km numa caminhada, a partir de 15/2.",
      "Ensaio da semana 11 21 km numa caminhada, a partir de 15/3.", "Ensaio da semana 15 28 km numa caminhada, a partir de 12/4." ],
      css_select(".stretch__rehearsal div").map { it.text.squish }
  end

  test "o plano do Caminho traz as 17 semanas" do
    open_on Date.new(2026, 12, 29), map_url

    assert_equal <<~PLAN.lines(chomp: true), css_select(".plan tbody tr").map { |row| row.css("th, td").map { it.text.strip }.join(" | ") }
      1 | 4/1 | 10 km |  | 2 de 45 min | 2–3 kg | Use o calçado do Caminho desde já.
      2 | 11/1 | 11 km |  | 2 de 45 min | 3 kg | Cuide dos pés: pare no primeiro ponto quente.
      3 | 18/1 | 12 km |  | 2 de 45 min | 3–4 kg | Boa semana para incluir uma subida.
      4 | 25/1 | 10 km |  | 2 de 45 min | 3–4 kg | Semana de alívio: caminhadas leves.
      5 | 1/2 | 13 km |  | 3 de 45 min | 4–5 kg | Longa com morros. Começam as descidas, uma vez por semana.
      6 | 8/2 | 14,5 km | 6 km | 3 de 45 min | 4–5 kg | Primeiro fim de semana duplo. Mantenha a descida semanal. Carnaval na terça, 9/2.
      7 | 15/2 | 16 km | 8 km | 3 de 45 min | 5 kg | Continue com uma descida na semana.
      8 | 22/2 | 12 km |  | 2 de 45 min | 5 kg | Semana de alívio: caminhadas leves.
      9 | 1/3 | 17,5 km | 10 km | 3 de 45 min | 5–6 kg | Longa com morros. Hora de começar com os bastões.
      10 | 8/3 | 19 km | 10 km | 3 de 45 min | 6 kg | Meça a perda de suor: pese-se antes e depois da longa.
      11 | 15/3 | 21 km | 12 km | 3 de 45 min | 6–7 kg | Mantenha a descida semanal, leve os bastões na longa e teste o lanche da viagem.
      12 | 22/3 | 15 km |  | 2 de 45 min | 6–7 kg | Semana de alívio: caminhadas leves. Sexta-feira Santa em 26/3, Páscoa em 28/3.
      13 | 29/3 | 23 km | 15 km | 3 de 45 min | peso real | Na longa, busque 600 m de subida e anote seu ritmo na subida.
      14 | 5/4 | 25 km | 18 km | 3 de 45 min | peso real | Na longa, busque de 800 a 1.000 m de subida.
      15 | 12/4 | 28 km | 20 km | 2 de 45 min | kit completo | Ensaio geral, com tudo como na viagem. É o último fim de semana duplo.
      16 | 19/4 | 15 km |  | 2 de 45 min | peso real | Semana de redução, com 25% menos volume. Tiradentes na quarta, 21/4.
      17 | 26/4 | 10 km |  | 2 de 30 min | metade do peso | Longa leve na segunda, 26/4. Descanse na sexta, 30/4. No sábado você viaja, e no domingo começa a andar.
    PLAN
    assert_equal %w[ 3 7 11 15 ], css_select(".plan .plan__rehearsal th").map(&:text)
  end

  test "com a rota inteira andada o Caminho abre em Aparecida" do
    travel_whole_world @user
    open_on Date.current, map_url

    assert_select ".place h1", text: "Aparecida"
    assert_select ".stretch li[data-reached=true]", 16
  end

  test "na viagem o Caminho não pede ensaio que faltou nem carimba a cidade pulada" do
    walk_on @user, 21, on: Date.new(2027, 5, 2)
    walk_on @user, 24, on: Date.new(2027, 5, 3)
    open_on Date.new(2027, 5, 4), map_url

    assert_select ".place", text: /Terça, 4 de maio, 20 km\s+Campista\s+Próxima parada\. Faltam 20 km\./
    assert_select ".stretch[data-state=current] .stretch__period", text: "De 2 a 7 de maio, 127 km a pé, dia 3 agora"
    assert_equal [ "Paraisópolis carimbada", "Luminosa carimbada" ], css_select(".stretch li[data-reached=true]").map { it.text.squish }
    assert_equal [ *[ 12, 16, 21 ].map { "#{it} km numa caminhada. Cumprido em 2/5." }, "28 km numa caminhada." ],
      css_select(".stretch__rehearsal p").map { it.text.strip }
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

    get map_url
    assert_select ".place", text: /Domingo, 2 de maio, 21 km\s+Paraisópolis\s+Próxima parada\. A viagem começa em 2\/5\./
    assert_select ".place", text: /Falta/, count: 0

    open_on Date.new(2027, 5, 2), root_url
    assert_select "[data-testid=next-stop]", text: /Paraisópolis\s+Faltam 21 km/
    assert_select "[data-testid=next-stop]", text: /A viagem começa/, count: 0
  end

  test "a Semana, o Caminho, a Credencial e Caminhadas não usam palavra de jogo numa semana comum, numa de ensaio nem na viagem" do
    [ Date.new(2027, 1, 6), Date.new(2027, 2, 15), Date.new(2027, 5, 4) ].each do |date|
      [ root_url, map_url, map_url(place: "luminosa"), credential_url, walks_url ].each do |url|
        open_on date, url

        assert_response :success
        assert_plain_words "#{url} em #{date}"
      end
    end
  end

  test "o quadro dos dias mostra a viagem inteira enquanto ela dura" do
    sign_in @user

    %w[ 2027-05-02 2027-05-05 2027-05-07 ].each do |date|
      assert_days "Os dias da viagem", "2027-05-02".."2027-05-07", on: date
    end
  end

  test "no treino o quadro dos dias vai de segunda a domingo" do
    sign_in @user

    assert_days "Os dias da semana 1", "2027-01-04".."2027-01-10", on: "2026-12-28"
    assert_days "Os dias desta semana", "2027-04-26".."2027-05-02", on: "2027-05-01"
  end

  test "antes de 4/1 a Semana mostra a semana 1, e a caminhada de hoje fica nas outras" do
    travel_to Date.new(2026, 12, 28).noon
    sign_in @user
    post walks_url, params: { walk: { km: "5", walked_on: "2026-12-28" } }

    get root_url
    assert_select ".flash--notice", text: "Caminhada registrada."
    assert_select "[data-testid=profile] svg[aria-label*='Você está no km 0 de']"
    assert_select "[data-testid=week]" do
      assert_select "h1", text: "Semana 1 de 17"
      assert_select "li[data-done=false]", text: /Caminhada longa de 10 km/
      assert_select "li[data-done=false]", text: /2 caminhadas de 45 min/
      assert_select ".week-notes", text: /Mochila\s+2–3 kg/
    end

    get walks_url
    assert_select "p", text: "As caminhadas começam a contar em 4 de janeiro."
    assert_select "[data-testid=others] a", text: "Antes de 4 de janeiro"
    assert_equal [ "0 km", "de 520 km de treino" ], css_select("[data-testid=totals] p").map(&:text).drop(1)

    get walks_url(others: 1)
    assert_equal [ "seg, 28/12/2026" ], css_select(".walk__day").map(&:text)
  end

  test "Caminhadas em fevereiro: as semanas, o que cada caminhada cumpriu e os totais" do
    walk_until_february
    open_on Date.new(2027, 2, 10), walks_url

    assert_equal [ "6", "5", "4", "3", "2", "1" ], css_select("[data-week]").map { it["data-week"] }
    assert_equal [ "Semana 6 8 a 14 de fevereiro, em andamento 14,5 km", "Semana 5 1º a 7 de fevereiro, com carimbo 26 km",
      "Semana 4 25 a 31 de janeiro, com carimbo 18,2 km", "Semana 3 18 a 24 de janeiro, semana de ensaio, com carimbo, ensaio cumprido 20,7 km",
      "Semana 2 11 a 17 de janeiro, com carimbo 19,8 km", "Semana 1 4 a 10 de janeiro, com carimbo 18,6 km" ], css_select(".walk-group__header").map { it.css("h2, p, strong").map(&:text).join(" ").squish }

    assert_equal [ "sáb, 6/2", "14 km", "2h54 12:26 por km", "280 m de subida", "4 kg na mochila", "Longa da semana Carimbo de Andradas" ], row_texts("sáb, 6/2")
    assert_equal [ "sáb, 23/1", "12,5 km", "2h35 12:24 por km", "", "", "Longa da semana Ensaio de 12 km" ], row_texts("sáb, 23/1")
    assert_equal [ "ter, 5/1", "4,1 km", "49 min 11:57 por km", "", "", "Caminhada de 45 min" ], row_texts("ter, 5/1")
    assert_select ".walk--long", 6
    assert_select ".walk__stamp", text: "Carimbo de Andradas", count: 1
    assert_select ".walk__rehearsal", text: "Ensaio de 12 km", count: 1

    assert_select "section[data-testid=totals][aria-labelledby=totals-title] #totals-title", text: "No Caminho da Fé"
    assert_equal [ "No Caminho da Fé", "117,8 km", "de 520 km de treino" ], css_select("[data-testid=totals] p").map(&:text)
    assert_equal [ "Caminhadas 17", "Tempo andando 24h07", "Subida 1.535 m", "A mais longa 14,5 km" ], css_select("[data-testid=totals] dl div").map { it.text.squish }
    assert_plain_words "Caminhadas"
  end

  test "na viagem Caminhadas junta os dias dela num grupo, e o quadro separa os km" do
    walk_on @user, 430, on: Date.new(2027, 4, 10)
    walk_on @user, 21, on: Date.new(2027, 5, 2)
    walk_on @user, 24, on: Date.new(2027, 5, 3)
    open_on Date.new(2027, 5, 3), walks_url

    assert_select "[data-trip=o_caminho]" do
      assert_select "h2", text: "A viagem"
      assert_select "p", text: "2 a 7 de maio"
      assert_select ".walk-group__km", text: "45 km"
      assert_equal [ "Carimbo de Luminosa", "Carimbo de Paraisópolis" ], css_select("[data-trip] .walk__feats").map { it.text.squish }
    end
    assert_equal [ "475 km", "430 de 520 km de treino", "45 de 127 km de viagem" ], css_select("[data-testid=totals] p").map(&:text).drop(1)
    assert_plain_words "Caminhadas na viagem"
  end

  test "a caminhada de 7/5 é a última que conta: a de 8/5 vai para as outras" do
    walk_on @user, 20, on: Date.new(2027, 5, 7)
    walk_on @user, 6, on: Date.new(2027, 5, 8)
    open_on Date.new(2027, 5, 8), walks_url

    assert_equal [ "sex, 7/5" ], css_select(".walk__day").map(&:text)
    assert_equal "20 km", css_select("[data-testid=totals] p")[1].text
    assert_select "[data-testid=others] a", text: "Fora da peregrinação"

    get walks_url(others: 1)
    assert_equal [ "sáb, 8/5/2027" ], css_select(".walk__day").map(&:text)
  end

  # O caso do mockup semana-terminada.html: o GPS marcou 122 dos 127 km.
  test "em 8/5 com 122 dos 127 km, a Semana e o Caminho mostram o que foi andado, sem arredondar" do
    walk_on @user, 520, on: Date.new(2027, 1, 23)
    walk_short_trip
    open_on Date.new(2027, 5, 8), root_url

    assert_select "[data-testid=finished]" do
      assert_select "p", text: "Caminho da Fé, de 2 a 7 de maio de 2027"
      assert_equal [ "122 km", "520 km", "0 de 17", "3 de 4" ], css_select("[data-testid=finished] dd").map(&:text)
      assert_select "dt", text: "andados na viagem, numa rota de 127"
      assert_equal [ "Dom 2 20,5 km", "Seg 3 23 km", "Ter 4 19 km", "Qua 5 13,5 km", "Qui 6 27 km", "Sex 7 19 km" ], css_select("[data-day]").map { it.text.squish }
    end
    assert_select "[data-testid=profile] svg[aria-label*='Seus km vão até o km 283 de 288']"
    assert_match(/ L1231\.5 \S+\z/, css_select(".route-profile__line").last["d"])
    assert_select ".route-profile__stop--strong text", 2
    assert_plain_words "Semana terminada"

    get map_url
    assert_select ".place h1", text: "Pedrinhas"
    assert_select ".place__situation", 0
    assert_select "main", text: /\bagora\b|Próxima parada|Falta/, count: 0
    assert_plain_words "Caminho terminado"

    get credential_url
    assert_select "h1", text: "Peregrinações feitas"
    assert_select ".stamp", 15
    assert_select ".credential__blank[aria-label=?]", "Aparecida, sem carimbo", 1
    assert_equal [ "122 km", "520 km", "0 de 17", "3 de 4" ], css_select("[data-pilgrimage=caminho_da_fe] dd").map(&:text)
    assert_select "a[href=?]", credential_certificate_path, 0
    assert_plain_words "Credencial terminada"

    get walks_url(pilgrimage: "caminho_da_fe")
    assert_equal [ "642 km", "520 de 520 km de treino", "122 de 127 km de viagem" ], css_select("[data-testid=totals] p").map(&:text).drop(1)
  end

  test "Peregrinações feitas só aparece a partir de 8/5, com a credencial guardada" do
    walk_on @user, 520, on: Date.new(2027, 1, 23)
    walk_trip
    open_on Date.new(2027, 5, 7), credential_url
    assert_select "[data-testid=cover]", 1
    assert_no_match "Peregrinações feitas", response.body

    open_on Date.new(2027, 5, 8), credential_url
    assert_select "[data-testid=cover]", 0
    assert_select "[data-pilgrimage=caminho_da_fe]" do
      assert_select "h2", text: "Caminho da Fé"
      assert_select "p", text: "2 a 7 de maio de 2027"
      assert_select "p", text: "De Consolação a Aparecida"
      assert_select ".stamp", 16
      assert_select "dt", text: "na viagem, em 6 dias"
      assert_select "a[data-testid=certificate-box]", text: /Aparecida\s+7 de maio de 2027/
    end
  end

  test "a caminhada de 7/5 que chega do Strava em 8/5 ainda conta e ainda faz festa" do
    walk_trip days: 5
    @user.create_strava_connection!(athlete_id: 1, access_token: "t", refresh_token: "r", expires_at: 1.day.from_now(Time.utc(2027, 5, 8)), scopes: "read,activity:read_all")
    Strava::Client.test_double = FakeStravaClient.new(activities_list: [ strava_activity(1, "2027-05-07", km: 20), strava_activity(2, "2027-05-08", km: 3) ])
    open_on Date.new(2027, 5, 8), root_url

    post strava_sync_url, params: { force: 1 }
    assert_redirected_to celebration_url
    follow_redirect!
    assert_select "h1", text: "Você chegou ao Santuário de Aparecida"
    keys = css_select("input[name='keys[]']").map { it["value"] }
    assert_equal %w[ region:o_caminho landmark:aparecida ], keys

    post celebration_url, params: { keys: keys }
    follow_redirect!
    assert_select "[data-testid=finished] dd", text: "127 km"
    assert_select ".flash--notice", text: "2 caminhadas novas do Strava."
    assert_equal [ Date.new(2027, 5, 7), 127 ], @user.reload.journey.certificate.then { [ it.arrived_on, it.trip_km ] }

    get walks_url(others: 1)
    assert_equal [ "sáb, 8/5/2027" ], css_select(".walk__day").map(&:text)
  ensure
    Strava::Client.test_double = nil
  end

  test "a caminhada de 7/5 registrada à mão em 8/5 também faz festa, e a de 8/5 só é registrada" do
    walk_trip days: 5
    open_on Date.new(2027, 5, 8), new_walk_url

    post walks_url, params: { walk: { km: "3", walked_on: "2027-05-08" } }
    assert_redirected_to root_url

    post walks_url, params: { walk: { km: "20", walked_on: "2027-05-07" } }
    assert_redirected_to celebration_url
  end

  test "abrir as telas não grava missão nem comemoração, nem com festa pendente" do
    walk_until_february
    travel_to Date.new(2027, 2, 10).noon
    sign_in @user
    assert @user.reload.pending_achievements.any?

    assert_no_difference [ -> { Mission.count }, -> { Celebration.count } ] do
      [ root_url, map_url, map_url(place: "barra"), credential_url, credential_certificate_url, walks_url, walks_url(others: 1),
        celebration_url, new_walk_url, edit_walk_url(@user.walks.first), new_stair_session_url, routes_url ].each { get it }
    end

    celebrate_all @user
    assert_no_difference([ -> { Mission.count }, -> { Celebration.count } ]) { get root_url }
    assert_response :success
  end

  private
    def open_on(date, url)
      travel_to date.noon
      sign_in @user
      celebrate_all @user
      get url
    end

    # As caminhadas do desenho aprovado: as datas, os km e os minutos são os do contrato do progresso.
    def walk_until_february
      [ [ "01-05", 4.1, 49 ], [ "01-07", 4.1, 50 ], [ "01-09", 10.4, 128 ], [ "01-12", 4.1, 48 ], [ "01-14", 4.1, 49 ], [ "01-16", 11.6, 142 ],
        [ "01-19", 4.1, 50 ], [ "01-21", 4.1, 48 ], [ "01-23", 12.5, 155 ], [ "01-26", 4.1, 49 ], [ "01-28", 4.1, 49 ], [ "01-30", 10, 122 ],
        [ "02-02", 4.1, 48 ], [ "02-04", 4.1, 50 ], [ "02-05", 3.8, 46 ] ].each do |day, km, minutes|
        walk_on @user, km, on: Date.parse("2027-#{day}"), minutes: minutes
      end

      walk_on(@user, 14, on: Date.new(2027, 2, 6), minutes: 174, load_kg: 4).update_column(:elevation_gain_m, 280)
      walk_on(@user, 14.5, on: Date.new(2027, 2, 10), minutes: 190).update_column(:elevation_gain_m, 1255)
    end

    # A linha do dia, campo por campo, sem o traçado nem os links.
    def row_texts(day)
      row = css_select(".walk").find { it.at_css(".walk__day").text == day }
      row.css(".walk__day, .walk__km, .walk__fact, .walk__feats").map { it.text.squish }
    end

    def assert_days(title, dates, on:)
      travel_to Date.parse(on).noon
      celebrate_all @user
      get root_url

      assert_select "#days-title", text: title
      assert_equal (Date.parse(dates.begin)..Date.parse(dates.end)).map(&:iso8601), css_select("[data-testid=days] [data-day]").map { it["data-day"] }, on
    end

    def open_celebration(date, except:)
      travel_to date.noon
      sign_in @user
      celebrate_all @user, except: except
      get celebration_url
      assert_response :success
    end

    def walk_trip(days: 6)
      [ 21, 24, 20, 14, 28, 20 ].first(days).each_with_index { |km, day| walk_on @user, km, on: Date.new(2027, 5, 2) + day }
    end

    def walk_short_trip
      [ 20.5, 23, 19, 13.5, 27, 19 ].each_with_index { |km, day| walk_on @user, km, on: Date.new(2027, 5, 2) + day }
    end

    def strava_activity(id, day, km:)
      { "id" => id, "sport_type" => "Walk", "name" => "Caminhada", "distance" => km * 1000.0, "moving_time" => 18_000, "total_elevation_gain" => 10.0,
        "start_date_local" => "#{day}T07:10:00Z", "map" => { "summary_polyline" => "" } }
    end

    def assert_plain_words(message)
      words = [ css_select("body").text, *css_select("[aria-label]").map { it["aria-label"] }, *css_select("[title]").map { it["title"] } ].join(" ")
      assert_no_match(/\bchefe|\bfase|viajante|missão|região|\bXP\b|nível/i, words, message)
    end

    def open_all_screens(on:)
      travel_to Date.parse(on).noon
      sign_in @user
      celebrate_all @user

      SCREENS.each do |screen|
        get public_send("#{screen}_url")
        assert_response :success, "#{screen} em #{on}"
        assert_no_match(/austral|três torres|patagônia/i, css_select("body").text, "#{screen} em #{on}")
      end
    end
end
