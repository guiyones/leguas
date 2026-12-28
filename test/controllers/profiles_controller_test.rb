require "test_helper"

class ProfilesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in :viajante }

  test "edita nome e meta" do
    get edit_profile_url
    assert_response :success
    assert_select "input[name='user[name]']:not([autofocus])"
    assert_select "img[alt=?][src*='art/avatar/portrait']", "Tião"
    assert_select "input[name='user[avatar]']", 0

    patch profile_url, params: { user: { name: "Tião", daily_goal_km: "8" } }

    assert_redirected_to root_url
    assert_equal 8, users(:viajante).reload.daily_goal_km
  end

  test "salva os degraus da escada" do
    patch profile_url, params: { user: { name: "Tião", daily_goal_km: "3", stair_steps: "62" } }

    assert_equal 62, users(:viajante).reload.stair_steps
  end

  test "não aceita meta fora das opções" do
    patch profile_url, params: { user: { name: "Tião", daily_goal_km: "50" } }

    assert_response :unprocessable_entity
  end

  test "mais degraus que derrubam um chefe de escada levam à celebração" do
    play_test_world on: "2030-02-06"
    sign_in :viajante
    user = users(:viajante)
    climb_on user, 1, 11                          # 11 × 50 × 0,17 = 93,5 m; o Chefe B1 pede 100
    user.journey.achievement_keys.each { user.celebrate(it) }

    patch profile_url, params: { user: { name: "Tião", daily_goal_km: "3", stair_steps: "60" } }

    assert_redirected_to celebration_url
    assert_includes user.reload.pending_celebration_keys, "phase:b1"
  end

  test "não apaga os degraus de quem já registrou escada" do
    climb_on users(:viajante), 1, 5

    patch profile_url, params: { user: { name: "Tião", daily_goal_km: "3", stair_steps: "" } }

    assert_response :unprocessable_entity
    assert_select ".field-error", text: /Degraus/
    assert_equal 50, users(:viajante).reload.stair_steps
  end
end
