require "application_system_test_case"

class MapTest < ApplicationSystemTestCase
  SCREENS = [ [ 1366, 768 ], [ 1920, 1080 ] ].freeze

  setup do
    travel_to Date.new(2027, 2, 10).noon
    walk_on users(:viajante), 97, on: Date.new(2027, 1, 9)   # Andradas carimbada
    sign_in_as users(:viajante)
  end

  teardown do
    reset_viewport
    Strava::Client.test_double = nil
  end

  SCREENS.each do |width, height|
    test "em #{width}x#{height} o perfil encosta no topo, o quadro vem embaixo e os trechos ficam lado a lado, sem rolagem horizontal" do
      open_map width, height, place: "luminosa"

      assert_equal rect_of(".topbar")["bottom"], rect_of(".route-band")["top"]
      assert_equal rect_of(".route-band")["bottom"], rect_of(".place")["top"]
      assert_equal page.evaluate_script("document.documentElement.clientWidth"), rect_of(".place")["width"]
      assert_operator rect_of(".place")["bottom"], :<, height
      assert_equal 5, all(".stretch").size
      assert_equal 1, page.evaluate_script("new Set([ ...document.querySelectorAll('.stretch') ].map(it => it.getBoundingClientRect().top)).size")
      assert_no_horizontal_scroll
    end

    test "em #{width}x#{height} nenhuma cidade da lista quebra linha, no treino nem na viagem" do
      [ Date.new(2027, 2, 10), Date.new(2027, 5, 4) ].each do |date|
        travel_to date.noon
        open_map width, height

        heights = page.evaluate_script("[ ...document.querySelectorAll('.stretch li a') ].map(it => it.getBoundingClientRect().height)")
        assert_equal 16, heights.size
        assert_equal 1, heights.uniq.size, "#{date}: #{heights}"
      end
    end
  end

  SCREENS.each do |width, height|
    test "em #{width}x#{height} o plano aberto vai de uma ponta à outra dos trechos, sem rolagem horizontal" do
      open_map width, height
      find("summary", text: "O plano, semana por semana").click
      assert_selector ".plan tbody tr", count: 17

      assert_equal rect_of(".stretch")["left"], rect_of(".plan table")["left"]
      assert_equal rect_of(".stretch:last-child")["right"], rect_of(".plan table")["right"]
      assert_no_horizontal_scroll
    end
  end

  test "trocar de cidade não fecha o plano aberto" do
    open_map 1366, 768
    find("summary", text: "O plano, semana por semana").click

    find(".stretch a", text: "Campista").click
    assert_place_open "Campista"

    assert_selector ".plan[open] tbody tr", count: 17
  end

  test "pelo teclado, o plano mostra o foco e abre com Enter" do
    open_map 1366, 768
    page.execute_script "document.querySelector('.stretch:last-child li:last-child a').focus()"

    page.driver.browser.action.send_keys(:tab).perform
    assert_selector ".plan summary:focus-visible"
    assert_equal "solid", outline_of(".plan summary")

    page.driver.browser.action.send_keys(:enter).perform
    assert_selector ".plan[open] table"
  end

  test "clicar no perfil e na lista troca a cidade em tudo, sem recarregar nem sair do lugar" do
    open_map 1366, 768
    assert_place_open "Serra dos Lima"
    mark_page
    page.execute_script "window.scrollTo(0, 120)"

    find("[data-testid=profile] a", text: "Luminosa").find("text").click
    assert_place_open "Luminosa", path: map_path(place: "luminosa")

    find(".stretch a", text: "Campista").click
    assert_place_open "Campista", path: map_path(place: "campista")

    assert_same_page
    assert_equal 120, scroll_top
  end

  test "voltar no navegador volta à cidade anterior, e avançar vai de novo" do
    open_map 1366, 768
    find(".stretch a", text: "Campista").click
    assert_place_open "Campista"
    find("[data-testid=profile] a", text: "Luminosa").find("text").click
    assert_place_open "Luminosa"
    find(".stretch a", text: "Luminosa").click     # a mesma cidade não entra de novo no histórico
    assert_no_selector "turbo-frame[busy]"
    assert_place_open "Luminosa"

    page.go_back
    assert_place_open "Campista", path: map_path(place: "campista")
    page.go_back
    assert_place_open "Serra dos Lima", path: map_path
    page.go_forward
    assert_place_open "Campista", path: map_path(place: "campista")
  end

  { "numa cidade nova" => "Pedrinhas", "na cidade já aberta" => "Luminosa" }.each do |which, clicked|
    test "voltar antes de o clique #{which} responder cancela o clique" do
      open_map 1366, 768
      find(".stretch a", text: "Campista").click
      assert_place_open "Campista"
      find(".stretch a", text: "Luminosa").click
      assert_place_open "Luminosa"

      answer_click_during_the_way_back
      find(".stretch a", text: clicked).click
      page.go_back
      assert_selector "html[data-way-back=answered]"

      assert_place_open "Campista", path: map_path(place: "campista")
      page.go_back
      assert_place_open "Serra dos Lima", path: map_path
    end
  end

  test "abrir uma cidade enquanto a busca do Strava roda não cancela a busca" do
    connect_strava_with_a_walk
    open_map 1366, 768

    answer_page_after_the_town
    click_on "Buscar no Strava"
    find(".stretch a", text: "Campista").click

    assert_text "1 caminhada nova do Strava."
    assert_current_path root_path
  end

  test "clicar numa cidade e logo em Semana abre a Semana" do
    open_map 1366, 768

    answer_page_after_the_town
    find(".stretch a", text: "Campista").click
    click_on "Semana"

    assert_selector "[data-testid=dashboard]"
    assert_current_path root_path
  end

  test "pelo teclado, a cidade do perfil abre e o foco vai para o nome dela" do
    open_map 1366, 768
    mark_page

    page.execute_script "document.querySelector('[data-testid=profile] a[href*=luminosa]').focus()"
    page.driver.browser.action.send_keys(:enter).perform

    assert_place_open "Luminosa"
    assert_selector ".place h1:focus-visible", text: "Luminosa"
    assert_equal "solid", outline_of(".place h1")
    assert_same_page
  end

  test "com o mouse, o foco vai para o nome da cidade sem contorno" do
    open_map 1366, 768

    { "Luminosa" => "[data-testid=profile] a text", "Campista" => ".stretch a" }.each do |name, link|
      find(link, text: name).click

      assert_selector ".place h1:focus", text: name
      assert_equal "none", outline_of(".place h1")
    end
  end

  test "com a sessão encerrada, clicar numa cidade abre a tela de entrar inteira, e depois dela a cidade" do
    open_map 1366, 768
    users(:viajante).sessions.destroy_all

    find(".stretch a", text: "Campista").click

    # Primeiro o endereço: ler um texto enquanto a página é trocada derruba o chromedriver.
    assert_current_path new_session_path
    assert_selector "h1", text: "Entrar"
    assert_selector "header.topbar", count: 1
    assert_no_selector "turbo-frame, .place"
    assert_no_text "Content missing"

    enter_code_for users(:viajante)
    assert_place_open "Campista", path: map_path(place: "campista")
  end

  test "com a janela baixa e a página no fim, trocar a cidade não faz a página pular" do
    open_map 1366, 600, place: "luminosa"
    scroll_to_the_end
    before = scroll_top

    find(".stretch a", text: "Pedrinhas").click
    assert_place_open "Pedrinhas"

    # Só sobe se a página nova ficou mais curta, e só até o fim dela.
    assert_equal [ before, page.evaluate_script("document.documentElement.scrollHeight - window.innerHeight") ].min, scroll_top
    assert_selector ".place h1:focus", text: "Pedrinhas"
  end

  test "Ctrl+clique numa cidade do perfil abre outra aba e deixa a atual como está" do
    open_map 1366, 768

    luminosa = window_opened_by { find("[data-testid=profile] a", text: "Luminosa").find("text").click(:control) }

    assert_place_open "Serra dos Lima", path: map_path
    within_window(luminosa) { assert_place_open "Luminosa", path: map_path(place: "luminosa") }
  ensure
    luminosa&.close
  end

  private
    def scroll_to_the_end = page.execute_script("window.scrollTo(0, document.documentElement.scrollHeight)")
    def scroll_top = page.evaluate_script("Math.round(window.scrollY)")

    def open_map(width, height, **params)
      resize_viewport width, height
      visit map_url(params)
      assert_selector ".place h1"
    end

    def assert_place_open(name, path: nil)
      assert_selector ".place h1", text: name
      assert_selector "[data-testid=profile] a[aria-current=true]", text: name, count: 1
      assert_selector ".stretch a[aria-current=true]", text: name, count: 1
      assert_current_path path if path
    end

    def outline_of(selector) = page.evaluate_script("getComputedStyle(document.querySelector('#{selector}')).outlineStyle")

    # Força a ordem ruim: o clique só vai ao servidor quando o voltar acontece, e a página de volta
    # espera meio segundo, tempo de sobra para a resposta do clique chegar antes dela.
    def answer_click_during_the_way_back
      page.execute_script <<~JS
        addEventListener("turbo:before-fetch-request", (event) => {
          if (event.target.id === "place") {
            event.preventDefault()
            addEventListener("popstate", () => event.detail.resume(), { once: true })
          } else if (event.target === document.documentElement) {
            event.preventDefault()
            setTimeout(() => {
              document.documentElement.dataset.wayBack = "answered"
              event.detail.resume()
            }, 500)
          }
        })
      JS
    end

    # A cidade só é pedida com a página já a caminho, e a página só é pedida com a cidade na tela.
    def answer_page_after_the_town
      page.execute_script <<~JS
        const pageOnItsWay = new Promise((resolve) => {
          addEventListener("turbo:before-fetch-request", (event) => {
            if (event.target.id === "place") {
              event.preventDefault()
              pageOnItsWay.then(() => event.detail.resume())
            } else if (event.target === document.documentElement || event.target.matches("form")) {
              event.preventDefault()
              addEventListener("turbo:frame-load", () => setTimeout(() => event.detail.resume(), 300), { once: true })
              resolve()
            }
          })
        })
      JS
    end

    def connect_strava_with_a_walk
      users(:viajante).create_strava_connection!(athlete_id: 1, access_token: "tok", refresh_token: "ref", synced_at: 1.minute.ago,
                                                 expires_at: 1.hour.from_now, scopes: "read,activity:read_all")
      Strava::Client.test_double = FakeStravaClient.new(activities_list: [
        { "id" => 1, "sport_type" => "Walk", "name" => "Caminhada", "distance" => 2_000.0, "moving_time" => 1_200,
          "total_elevation_gain" => 10.0, "start_date_local" => "#{Date.current.iso8601}T07:10:00Z", "map" => { "summary_polyline" => "" } }
      ])
    end

    # Some se a página recarregar.
    def mark_page = page.execute_script("window.samePage = true")
    def assert_same_page = assert(page.evaluate_script("window.samePage"), "a página recarregou")

    def rect_of(selector) = page.evaluate_script("document.querySelector('#{selector}').getBoundingClientRect().toJSON()")
end
