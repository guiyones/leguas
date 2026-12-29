require "application_system_test_case"

class DashboardTest < ApplicationSystemTestCase
  BLOCKS = %w[ profile week days next-stop rehearsals weeks ].freeze
  SCREENS = [ [ 1366, 768 ], [ 1920, 1080 ] ].freeze

  setup do
    travel_to Date.new(2027, 2, 15).noon
    walk_on users(:viajante), 11.5, on: Date.new(2027, 2, 6)   # a longa sai reduzida: o caso com mais texto
    sign_in_as users(:viajante)
  end

  teardown { reset_viewport }

  SCREENS.each do |width, height|
    test "em #{width}x#{height} o perfil fica no topo e os itens da semana acima da dobra, sem rolagem horizontal" do
      resize_viewport width, height
      visit root_url

      BLOCKS.each { assert_selector "[data-testid=#{it}]" }
      assert_no_horizontal_scroll
      assert_operator rect_of("challenges")["bottom"], :<=, height
      assert_operator rect_of("next-stop")["left"], :>, rect_of("week")["right"]
      assert_equal page.evaluate_script("document.querySelector('.topbar').getBoundingClientRect().bottom"), rect_of("profile")["top"]
    end

    test "em #{width}x#{height} nenhum nome do perfil sai da faixa nem encosta no vizinho" do
      resize_viewport width, height
      visit root_url

      assert_empty names_outside_the_band
      # Os nomes são paralelos: a distância entre dois vizinhos precisa caber a letra.
      assert_operator distances_between_names.min, :>=, 14.5
    end
  end

  test "em janela estreita os blocos empilham, sem rolagem horizontal" do
    resize_viewport 390, 844
    visit root_url

    BLOCKS.each { assert_selector "[data-testid=#{it}]" }
    assert_no_horizontal_scroll
    assert_equal rect_of("week")["left"], rect_of("next-stop")["left"]
  end

  test "clicar numa cidade do perfil abre a história dela no Mapa, já na tela" do
    resize_viewport 1366, 768
    visit root_url

    find("[data-testid=profile] a[href*=luminosa] text").click

    assert_luminosa_in_view
  end

  test "as cidades do perfil também abrem pelo teclado" do
    resize_viewport 1366, 768
    visit root_url

    link = find("[data-testid=profile] a[href*=luminosa]")
    page.execute_script "arguments[0].focus()", link
    assert_equal "Luminosa", page.evaluate_script("document.activeElement.textContent.trim()")
    page.driver.browser.action.send_keys(:enter).perform

    assert_luminosa_in_view
  end

  private
    def rect_of(block)
      page.evaluate_script("document.querySelector('[data-testid=#{block}]').getBoundingClientRect().toJSON()")
    end

    def assert_luminosa_in_view
      assert_current_path map_path(place: "luminosa")
      within("[data-place=Luminosa]") { assert_selector ".place__story", text: "banana" }
      assert_equal 1, all("[data-testid=map] details[open]").size
      assert_selector "[data-place=Luminosa] summary:focus"
      assert page.evaluate_script(<<~JS), "a Luminosa ficou fora da tela"
        (() => {
          const { top, bottom } = document.querySelector("[data-place=Luminosa] summary").getBoundingClientRect()
          return top >= 0 && bottom <= window.innerHeight
        })()
      JS
    end

    def names_outside_the_band
      page.evaluate_script <<~JS
        (() => {
          const band = document.querySelector("[data-testid=profile]").getBoundingClientRect()
          return [ ...document.querySelectorAll("[data-testid=profile] a text") ].filter(text => {
            const { left, right, bottom } = text.getBoundingClientRect()
            return left < 0 || right > window.innerWidth || bottom > band.bottom
          }).map(text => text.textContent)
        })()
      JS
    end

    def distances_between_names
      page.evaluate_script <<~JS
        (() => {
          const starts = [ ...document.querySelectorAll("[data-testid=profile] a text") ].map(text => Number(text.getAttribute("x")))
          return starts.slice(1).map((x, index) => (x - starts[index]) * Math.sin(38 * Math.PI / 180))
        })()
      JS
    end
end
