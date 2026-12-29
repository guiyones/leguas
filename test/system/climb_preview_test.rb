require "application_system_test_case"

class ClimbPreviewTest < ApplicationSystemTestCase
  test "o desnível aparece com o atalho e muda com os degraus" do
    play_test_world on: "2030-01-10"
    sign_in_as users(:viajante)          # 50 degraus

    visit new_stair_session_url
    click_on "10"
    assert_text "≈ 85 m de desnível"

    fill_in "Quantos degraus tem uma subida?", with: "60"
    assert_text "≈ 102 m de desnível"
  end
end
