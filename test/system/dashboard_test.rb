require "application_system_test_case"

class DashboardTest < ApplicationSystemTestCase
  BLOCKS = %w[ week days map weeks ].freeze
  SCREENS = [ [ 1366, 768 ], [ 1920, 1080 ] ].freeze

  setup { sign_in_at Date.new(2027, 1, 6) }

  # O tamanho emulado fica no navegador e valeria para os testes seguintes.
  teardown { page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride") }

  SCREENS.each do |width, height|
    test "em #{width}x#{height} os quatro blocos aparecem sem rolagem horizontal, com a semana acima da dobra" do
      resize_viewport width, height
      visit root_url

      BLOCKS.each { assert_selector "[data-testid=#{it}]" }
      assert_no_horizontal_scroll
      assert_operator bottom_of("week"), :<=, height
      assert_operator left_of("map"), :>, left_of("week")
    end
  end

  test "em janela estreita os blocos empilham, sem rolagem horizontal" do
    resize_viewport 390, 844
    visit root_url

    BLOCKS.each { assert_selector "[data-testid=#{it}]" }
    assert_no_horizontal_scroll
    assert_equal left_of("week"), left_of("map")
  end

  SCREENS.each do |width, height|
    test "em #{width}x#{height} a cidade abre a história e as dicas, uma por vez, sem rolagem horizontal" do
      resize_viewport width, height
      visit root_url
      assert_no_text "Onde dormir"

      place("Luminosa").find("summary").click
      within(place("Luminosa")) { assert_text "Indicação de quem fez o caminho" }
      assert_no_horizontal_scroll

      place("Campista").find("summary").click
      within(place("Campista")) { assert_text "Onde dormir" }
      within(place("Luminosa")) { assert_no_text "Indicação de quem fez o caminho" }
      assert_no_horizontal_scroll
    end
  end

  test "a primeira frase do próximo marco some quando a história abre, também pelo teclado" do
    resize_viewport 1366, 768
    visit root_url

    within place("Andradas") do
      assert_selector ".place__teaser"
      find("summary").send_keys :enter
      assert_selector ".place__story", text: "parapentes"
      assert_no_selector ".place__teaser"
    end
  end

  private
    def place(name) = find("[data-place='#{name}']")

    def sign_in_at(date)
      travel_to date.noon
      sign_in_as users(:viajante)
    end

    # O tamanho da janela do teste inclui a moldura do navegador; aqui vale o da página.
    def resize_viewport(width, height)
      page.driver.browser.execute_cdp("Emulation.setDeviceMetricsOverride", width: width, height: height, deviceScaleFactor: 1, mobile: false)
    end

    def assert_no_horizontal_scroll
      assert_equal page.evaluate_script("document.documentElement.clientWidth"), page.evaluate_script("document.documentElement.scrollWidth")
    end

    def bottom_of(block) = rect_of(block, "bottom")
    def left_of(block) = rect_of(block, "left")

    def rect_of(block, side)
      page.evaluate_script("document.querySelector('[data-testid=#{block}]').getBoundingClientRect().#{side}")
    end
end
