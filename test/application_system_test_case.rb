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
      fill_in "Email", with: user.email_address
      click_on "Receber código"
      assert_text "CÓDIGO"
      fill_in "Código de 6 dígitos", with: user.auth_tokens.order(:created_at).last.code
      click_on "Entrar"
      assert_selector "[data-testid=dashboard]"
    end
end
