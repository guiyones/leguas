require "test_helper"

class User::Journey::CertificateTest < ActiveSupport::TestCase
  setup do
    play_test_world on: "2030-02-20"
    @user = users(:viajante)
  end

  test "não existe antes da chegada, nem num mundo sem viagem" do
    walk_on @user, 60, on: Date.new(2030, 1, 9)
    assert_nil certificate

    World.current = World.new([ world_data("01_alpha") ])
    assert_nil certificate
  end

  test "vai do primeiro dia andado até o da chegada, com as cidades da viagem" do
    walk_on @user, 40, on: Date.new(2030, 2, 5)
    walk_on @user, 30, on: Date.new(2030, 2, 8)

    assert_equal [ Date.new(2030, 2, 5), Date.new(2030, 2, 8) ], [ certificate.began_on, certificate.arrived_on ]
    assert_equal [ "Marco A2", "Marco B2" ], [ certificate.departure.name, certificate.arrival.name ]
    assert_equal %w[ b2_mark ], certificate.landmarks.map(&:key)
  end

  test "conta os km e os dias até a chegada, sem os de depois nem os dias só de escada" do
    climb_on @user, 5, on: Date.new(2030, 2, 4)
    walk_on @user, 40, on: Date.new(2030, 2, 5)
    walk_on @user, 20, on: Date.new(2030, 2, 8)
    walk_on @user, 12.5, on: Date.new(2030, 2, 8)
    walk_on @user, 9, on: Date.new(2030, 2, 12)

    assert_equal 72.5, certificate.trip_km
    assert_equal 2, certificate.trip_days
    assert_equal Date.new(2030, 2, 5), certificate.began_on
  end

  test "o treino conta os km de verdade e as semanas do plano" do
    walk_on @user, 9, on: Date.new(2030, 1, 2)
    walk_on @user, 11.3, on: Date.new(2030, 1, 9)
    walk_on @user, 70, on: Date.new(2030, 2, 4)

    assert_equal 11.3, certificate.training_km
    assert_equal 4, certificate.training_weeks
  end

  private
    def certificate = User::Journey.new(@user.reload, world: World.current).certificate
end
