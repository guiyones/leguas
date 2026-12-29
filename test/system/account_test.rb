require "application_system_test_case"

class AccountTest < ApplicationSystemTestCase
  teardown { reset_viewport }

  test "muda o nome em Caminhadas, e o recusado mostra o erro sem precisar rolar" do
    travel_to Date.new(2027, 1, 6).noon
    sign_in_as users(:viajante)
    resize_viewport 1366, 500
    visit walks_url

    assert_no_field "Seu nome"
    find("summary", text: "Mudar o nome").click
    fill_in "Seu nome", with: "   "
    click_on "Salvar"

    assert_selector ".field-error", text: "Nome não pode ficar em branco"
    assert_selector "[data-testid=account] p", text: "Tião"
    assert_error_on_screen

    fill_in "Seu nome", with: "Bento"
    click_on "Salvar"
    assert_text "Nome atualizado."
    assert_selector "[data-testid=account] p", text: "Bento"
    assert_no_field "Seu nome"
  end

  private
    def assert_error_on_screen
      on_screen = "(() => { const box = document.querySelector('.field-error').getBoundingClientRect(); return box.top >= 0 && box.bottom <= innerHeight })()"
      page.document.synchronize(5, errors: [ Minitest::Assertion ]) { assert page.evaluate_script(on_screen), "o erro ficou fora da tela" }
    end
end
