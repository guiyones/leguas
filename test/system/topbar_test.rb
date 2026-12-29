require "application_system_test_case"

class TopbarSystemTest < ApplicationSystemTestCase
  teardown { reset_viewport }

  [ [ 1366, 768 ], [ 1920, 1080 ] ].each do |width, height|
    test "em #{width}x#{height} o topo cabe numa linha, sem rolagem horizontal em nenhuma tela" do
      travel_to Date.new(2027, 1, 6).noon
      sign_in_as users(:viajante)
      resize_viewport width, height

      %w[ / /map /phase /journal /trophies /walks /walks/new /stair_sessions/new /routes /routes/new /menu /profile/edit ].each do |path|
        visit path

        assert_selector "header.topbar"
        assert_operator page.evaluate_script("document.querySelector('.topbar').getBoundingClientRect().height"), :<, 90, path
        assert_no_horizontal_scroll path
      end
    end
  end
end
