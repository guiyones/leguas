require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "normaliza o email" do
    user = User.create!(email_address: "  Andarilho@Leguas.TEST ")

    assert_equal "andarilho@leguas.test", user.email_address
  end

  test "email precisa ser válido e único" do
    assert_not User.new(email_address: "sem-arroba").valid?
    assert_not User.new(email_address: users(:viajante).email_address.upcase).valid?
  end

  test "degraus de 1 a 1000" do
    user = users(:novato)
    assert user.update(stair_steps: nil)
    assert user.update(stair_steps: 1)
    assert user.update(stair_steps: 1000)
    assert_not user.update(stair_steps: 0)
    assert_not user.update(stair_steps: 1001)
    assert_not user.update(stair_steps: 2.5)
  end

  test "degraus não somem depois de registrar escada" do
    user = users(:viajante)
    climb_on user, 1, 5

    assert_not user.update(stair_steps: nil)
    assert_equal [ "Degraus não podem sumir depois que você registrou escada. A altura das suas subidas vem deles." ],
      user.errors.full_messages_for(:stair_steps)
  end

  test "a jornada do mundo atual é guardada até a próxima caminhada" do
    play_test_world on: "2030-01-10"
    user = users(:viajante)
    journey = user.journey

    assert journey.equal?(user.journey)

    user.walks.create!(km: 5, walked_on: Date.current)

    assert_not journey.equal?(user.journey)
    assert_equal [ 0, 5 ], [ journey.total_km, user.journey.total_km ]
  end

  test "jornada num mundo escolhido não é guardada" do
    user = users(:viajante)

    world = test_world
    assert_not user.journey(world: world).equal?(user.journey(world: world))
  end

  test "trocar de mundo troca a jornada guardada" do
    user = users(:viajante)
    journey = user.journey

    with_world(test_world) { assert_equal "a2", user.journey.current_phase.key }
    assert World.current.equal?(user.journey.world)
    assert_not_equal "a2", journey.current_phase.key
  end

  test "à meia-noite em que a próxima começa, a jornada guardada passa a ser a dela" do
    play_two_test_worlds on: "2030-04-08"
    user = users(:viajante)
    walk_on user, 5, on: Date.new(2030, 3, 31)
    travel_to Time.zone.local(2030, 3, 31, 23, 59, 59)
    assert_equal [ "world", 5 ], [ user.journey.world.key, user.journey.total_km ]

    travel_to Time.zone.local(2030, 4, 1)
    assert_equal [ "world_next", 0 ], [ user.journey.world.key, user.journey.total_km ]
  end

  test "mudar os degraus refaz a jornada guardada" do
    play_test_world on: "2030-02-06"
    user = users(:viajante)
    climb_on user, 1, 12                          # 102 m: derruba b1
    b1 = World.current.phase("b1")
    assert_equal :defeated, user.journey.boss_status(b1)

    user.update!(stair_steps: 40)                 # 81,6 m: volta a esperar
    assert_equal :waiting, user.journey.boss_status(b1)

    user.update!(stair_steps: 50)
    assert_equal :defeated, user.journey.boss_status(b1)
  end
end
