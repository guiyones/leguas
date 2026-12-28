require "application_system_test_case"

class BrowserResetTest < ApplicationSystemTestCase
  test "o navegador volta limpo entre um teste e outro" do
    visit root_url
    page.driver.browser.manage.add_cookie(name: "sobra", value: "1")
    page.execute_script("localStorage.setItem('sobra', '1')")

    Capybara.reset_session!
    visit root_url

    assert_not_includes page.driver.browser.manage.all_cookies.map { it[:name] }, "sobra"
    assert_nil page.evaluate_script("localStorage.getItem('sobra')")
  end
end
