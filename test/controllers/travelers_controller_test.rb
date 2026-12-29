require "test_helper"

class TravelersControllerTest < ActionDispatch::IntegrationTest
  test "viajante sem nome é mandado pras boas-vindas" do
    sign_in :novato

    get root_url

    assert_redirected_to new_traveler_url
  end

  test "boas-vindas pergunta o nome" do
    sign_in :novato

    get new_traveler_url

    assert_response :success
    assert_select "h1", text: "Qual é o seu nome?"
    assert_select "label", text: "Seu nome"
    assert_select "form.flex input:not([type=hidden])", 2           # o nome e o botão
    assert_no_match(/viajante|missão/, css_select("main").text)
    assert_select "input[name='user[name]'][autofocus]"
    assert_select "input[name='user[avatar]']", 0
  end

  test "salvar leva pro início e não mexe na meta diária" do
    sign_in :novato

    assert_no_changes -> { users(:novato).reload.daily_goal_km } do
      post traveler_url, params: { user: { name: "Zé", daily_goal_km: "5" } }
    end

    assert_redirected_to root_url
    assert_equal "Zé", users(:novato).reload.name
  end

  test "quem acabou de chegar registra a primeira caminhada" do
    user = User.create!(email_address: "estreante@leguas.test")
    sign_in user
    post traveler_url, params: { user: { name: "Nina" } }

    post walks_url, params: { walk: { km: "4", walked_on: Date.current.iso8601 } }

    assert_equal "Caminhada registrada.", flash[:notice]
    assert_equal [ 4 ], user.walks.map(&:km)
    assert_equal [ 3 ], user.missions.map(&:goal_km)
  end

  test "sem nome volta com erro" do
    sign_in :novato

    post traveler_url, params: { user: { name: "" } }

    assert_response :unprocessable_entity
    assert_select ".field-error"
  end

  test "quem já tem nome não vê as boas-vindas de novo" do
    sign_in :viajante

    get new_traveler_url

    assert_redirected_to root_url
  end

  test "sem nome ainda consegue sair" do
    sign_in :novato

    delete session_url

    assert_redirected_to new_session_url
  end
end
