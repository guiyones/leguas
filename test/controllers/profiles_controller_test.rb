require "test_helper"

class ProfilesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in :viajante }

  test "muda o nome e volta a Caminhadas" do
    patch profile_url, params: { user: { name: "Bento" } }

    assert_redirected_to walks_url
    assert_equal "Nome atualizado.", flash[:notice]
    assert_equal "Bento", users(:viajante).reload.name
  end

  test "nome recusado volta na mesma tela, com o campo aberto, o erro e o nome antigo no texto" do
    [ "", "A" * 21 ].each do |name|
      patch profile_url, params: { user: { name: name } }

      assert_response :unprocessable_entity
      assert_select "h1", text: "Caminhadas"
      assert_select ".topbar a[aria-current=true]", text: "Caminhadas"
      assert_select "[data-testid=account]" do
        assert_select "p", text: "Tião"
        assert_select "details[open] input[name='user[name]'][value=?]", name
        assert_select "details[open] .field-error", { count: 1, text: /\ANome / }
        assert_select "input[name='user[name]'][aria-invalid=true][aria-describedby=user_name_error]"
        assert_select "#user_name_error .field-error", 1
      end
      assert_equal "Tião", users(:viajante).reload.name
    end
  end

  test "só o nome muda: a meta diária, os degraus e o email ficam" do
    assert_no_changes -> { users(:viajante).reload.attributes.slice("daily_goal_km", "stair_steps", "email_address") } do
      patch profile_url, params: { user: { name: "Bento", daily_goal_km: "8", stair_steps: "9", email_address: "x@leguas.test" } }
    end
  end

  test "o endereço antigo do Perfil leva a Caminhadas" do
    get "/profile/edit"

    assert_redirected_to "/walks"
  end
end
