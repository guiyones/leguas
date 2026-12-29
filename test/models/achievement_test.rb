require "test_helper"

class AchievementTest < ActiveSupport::TestCase
  setup { @world = test_world }

  test "resolve cada tipo de chave" do
    assert_equal "Marco A1", Achievement.find("landmark:a1_mark", world: @world).subject.name
    assert_equal "Fase A2", Achievement.find("phase:a2", world: @world).subject.name
    assert_equal "Região Beta", Achievement.find("region:beta", world: @world).subject.name
    assert_equal "phase", Achievement.find("phase:a2", world: @world).kind
    assert_same @world.phase("a2").weeks.second, Achievement.find("week:a2:2", world: @world).subject
  end

  test "o que não faz mais festa também vira nil" do
    %w[ boss:a2 title:andarilho region:alpha phase:a1 ].each do |key|
      assert_nil Achievement.find(key, world: @world), key
    end
  end

  test "o certificado já mostra ele mesmo e as cidades da viagem" do
    shown = %w[ region:beta landmark:b2_mark landmark:a1_mark phase:b1 week:a2:1 ].select { Achievement.find(it, world: @world).on_certificate? }

    assert_equal %w[ region:beta landmark:b2_mark ], shown
  end

  test "chave desconhecida vira nil" do
    assert_nil Achievement.find("phase:nao_existe", world: @world)
    assert_nil Achievement.find("bobagem", world: @world)
    assert_nil Achievement.find("week:a2:9", world: @world)
    assert_nil Achievement.find("week:a1:1", world: @world)
    assert_nil Achievement.find("week", world: @world)
  end
end
