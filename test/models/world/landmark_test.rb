require "test_helper"

class World::LandmarkTest < ActiveSupport::TestCase
  test "o nome depois de \"de\" pede a crase que a chegada pede" do
    assert_equal "da Barra", landmark("Barra", "arrival" => "à Barra").of_name
    assert_equal "de Andradas", landmark("Andradas").of_name
  end

  private
    def landmark(name, data = {})
      World::Landmark.new({ "key" => name.downcase, "name" => name, "at_km" => 1 }.merge(data), phase: nil)
    end
end
