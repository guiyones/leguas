require "test_helper"

class World::LandmarkTest < ActiveSupport::TestCase
  test "o nome depois de \"de\" pede a crase que a chegada pede" do
    names = %w[ barra serra_dos_lima andradas aparecida ].map { World.current.landmark(it).of_name }

    assert_equal [ "da Barra", "da Serra dos Lima", "de Andradas", "de Aparecida" ], names
  end
end
