require "test_helper"
require_relative "test_helpers/capybara_chrome_reset"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 390, 844 ] do |options|
    options.binary = ENV.fetch("CHROME_BIN", "/usr/bin/chromium")
  end

  private
    # Sem comemoração pendente, a entrada é sempre o painel.
    def sign_in_as(user)
      celebrate_all user
      visit root_url
      enter_code_for user
      assert_selector "[data-testid=dashboard]"
    end

    # A partir da tela de entrar.
    def enter_code_for(user)
      fill_in "Email", with: user.email_address
      click_on "Receber código"
      assert_text "CÓDIGO"
      fill_in "Código de 6 dígitos", with: user.auth_tokens.order(:id).last.code
      click_on "Entrar"
    end

    # O tamanho da janela do teste inclui a moldura do navegador; aqui vale o da página.
    def resize_viewport(width, height)
      page.driver.browser.execute_cdp("Emulation.setDeviceMetricsOverride", width: width, height: height, deviceScaleFactor: 1, mobile: false)
    end

    # O tamanho emulado fica no navegador e valeria para os testes seguintes.
    def reset_viewport = page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride")

    def assert_no_horizontal_scroll(message = nil)
      assert_equal page.evaluate_script("document.documentElement.clientWidth"), page.evaluate_script("document.documentElement.scrollWidth"), message
    end
end
