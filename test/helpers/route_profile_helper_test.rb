require "test_helper"

class RouteProfileHelperTest < ActionView::TestCase
  include ApplicationHelper, StatHelper, WeeksHelper

  setup do
    travel_to Date.new(2027, 1, 6).noon
    @journey = User::Journey.new(users(:viajante), world: World.current)
  end

  test "sem escolha, ficam em negrito a próxima parada e o fim de cada parte" do
    assert_equal [ "Andradas", "Consolação", "Aparecida" ], strong_stops(selected: nil)
  end

  test "com uma cidade escolhida, só ela fica em negrito" do
    assert_equal [ "Luminosa" ], strong_stops(selected: luminosa)
    assert_equal [ "Águas da Prata" ], strong_stops(selected: World.current.place("start"))
  end

  test "a cidade escolhida ganha o anel e é a atual da lista" do
    render_profile selected: luminosa

    assert_select "a[aria-current=true]", { text: "Luminosa", count: 1 }
    assert_select "a[aria-current] .route-profile__ring", 1
    assert_select ".route-profile__ring", 1
  end

  test "sem escolha não há anel nem cidade atual" do
    render_profile selected: nil

    assert_select "a", 17
    assert_select ".route-profile__ring, a[aria-current]", 0
  end

  private
    def luminosa = World.current.landmark("luminosa")

    def strong_stops(selected:)
      User::Journey::Profile.new(@journey).stops.select { profile_stop_strong?(it, @journey, selected: selected) }.map(&:name)
    end

    def render_profile(selected:)
      concat route_profile(@journey, selected: selected)
    end
end
