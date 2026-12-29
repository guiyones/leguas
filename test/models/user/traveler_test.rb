require "test_helper"

class User::TravelerTest < ActiveSupport::TestCase
  test "viajante tem nome" do
    assert users(:viajante).traveler?
    assert_not users(:novato).traveler?
  end

  test "só conta o nome já salvo, não o do formulário" do
    users(:viajante).name = ""
    users(:novato).name = "Zé"

    assert users(:viajante).traveler?
    assert_not users(:novato).traveler?
  end

  test "no contexto traveler exige só o nome" do
    user = users(:novato)
    user.assign_attributes(name: "", daily_goal_km: 4)

    assert_not user.valid?(:traveler)
    assert_equal [ :name ], user.errors.attribute_names
    assert user.errors.of_kind?(:name, :blank)
  end

  test "viajante é válido só com o nome, sem meta nem avatar" do
    user = users(:novato)
    user.assign_attributes(name: "Zé", daily_goal_km: 4)

    assert user.valid?(:traveler)
    assert_not user.has_attribute?(:avatar)
  end

  test "nome até 20 caracteres" do
    user = users(:novato)
    user.name = "A" * 21

    assert_not user.valid?(:traveler)
  end

  test "sem contexto, usuário sem nome é válido (acabou de pedir código)" do
    assert users(:novato).valid?
  end
end
