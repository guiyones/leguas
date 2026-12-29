require "test_helper"

# As missões antigas só ficam guardadas: nada mais as cria nem as mostra.
class MissionTest < ActiveSupport::TestCase
  test "as guardadas continuam no banco depois de salvar e apagar caminhadas" do
    user = users(:viajante)
    mission = user.missions.create!(date: Date.current, goal_km: 3)

    walk = user.walks.create!(km: 5, walked_on: Date.current)
    walk.destroy

    assert_equal [ mission ], user.missions.reload.to_a
  end
end
