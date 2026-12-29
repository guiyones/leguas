require "test_helper"

# O contrato do progresso, com o mundo de verdade e as caminhadas do mockup.
# Roda em toda tarefa e nunca é ajustado para passar: se quebrar, o código é que mudou o
# que já foi caminhado.
class ProgressContractTest < ActiveSupport::TestCase
  # Data, km e minutos, como em docs/superpowers/specs/2026-12-28-rumo/caminhadas.html.
  WALKS = [
    [ "2027-01-05", "4.1", 49 ], [ "2027-01-07", "4.1", 50 ], [ "2027-01-09", "10.4", 128 ],
    [ "2027-01-12", "4.1", 48 ], [ "2027-01-14", "4.1", 49 ], [ "2027-01-16", "11.6", 142 ],
    [ "2027-01-19", "4.1", 50 ], [ "2027-01-21", "4.1", 48 ], [ "2027-01-23", "12.5", 155 ],
    [ "2027-01-26", "4.1", 49 ], [ "2027-01-28", "4.1", 49 ], [ "2027-01-30", "10", 122 ],
    [ "2027-02-02", "4.1", 48 ], [ "2027-02-04", "4.1", 50 ], [ "2027-02-05", "3.8", 46 ],
    [ "2027-02-06", "14", 174 ],
    [ "2027-02-10", "14.5", 190 ]
  ].freeze

  setup do
    @user = users(:viajante)
    @world = World.load(World::ROOT)
  end

  test "o treino até 10/2/2027" do
    travel_to Date.new(2027, 2, 10).noon
    WALKS.each { |date, km, minutes| walk_on @user, BigDecimal(km), on: Date.parse(date), minutes: minutes }

    journey = User::Journey.new(@user, world: @world)

    assert_equal BigDecimal("117.8"), journey.total_km
    assert_equal BigDecimal("36.47"), journey.position_km.round(2)
    assert_equal [ 1, 2, 3, 4, 5 ], journey.completed_weeks.map(&:region_number)
    assert_equal %w[ andradas ], @world.landmarks.select { journey.landmark_reached?(it) }.map(&:key)
    assert_equal Date.new(2027, 1, 23), journey.boss_defeated_on(@world.phase("ate_andradas"))
    assert_equal "serra_dos_lima", journey.next_milestone.subject.key
    assert_equal BigDecimal("30.8"), journey.km_to_next.round(1)
  end

  test "o segundo dia da viagem, em 4/5/2027" do
    travel_to Date.new(2027, 5, 4).noon
    walk_on @user, 21, on: Date.new(2027, 5, 2)
    walk_on @user, 24, on: Date.new(2027, 5, 3)

    assert_equal 206, User::Journey.new(@user, world: @world).position_km
  end
end
