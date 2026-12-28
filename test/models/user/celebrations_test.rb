require "test_helper"

class User::CelebrationsTest < ActiveSupport::TestCase
  setup do
    play_test_world on: "2030-01-10"
    @user = users(:viajante)
  end

  test "pendentes seguem a ordem do caminho" do
    log_walks @user, 20                           # 10 km no mapa: Marco A1 e o fim da A1

    assert_equal %w[ landmark:a1_mark phase:a1 ], pending_places
    assert_equal "landmark:a1_mark", @user.next_celebration_key
  end

  test "celebrar tira da lista e é idempotente" do
    log_walks @user, 20

    @user.celebrate("landmark:a1_mark")
    @user.celebrate("landmark:a1_mark")

    assert_equal %w[ phase:a1 ], pending_places
    assert_equal 1, @user.celebrations.count
  end

  test "editar caminhada esquece conquistas que deixaram de valer" do
    log_walks @user, 20
    celebrate_all @user

    @user.walks.first.update!(km: 10)

    assert_equal %w[ landmark:a1_mark ], @user.celebrations.pluck(:key)
  end

  test "reconquistar mostra de novo" do
    log_walks @user, 20
    celebrate_all @user

    @user.walks.first.destroy
    log_walks @user, 20

    assert_equal %w[ landmark:a1_mark phase:a1 ], pending_places
  end

  test "registrar caminhada esquece celebração gravada que o mundo não alcança mais" do
    log_walks @user, 20
    celebrate_all @user
    @user.celebrations.create!(key: "phase:b1")   # gravada antes de uma reorganização do mundo

    @user.walks.create!(km: 1, walked_on: Date.current - 1)

    assert_not_includes @user.celebrations.pluck(:key), "phase:b1"
    assert_includes @user.celebrations.pluck(:key), "phase:a1"
  end

  test "salvar caminhada não apaga comemoração de outro mundo" do
    @user.celebrations.create!(key: "phase:primeiros_passos")   # do Vento Austral
    @user.celebrations.create!(key: "week:primeiros_passos:1")
    @user.celebrations.create!(key: "landmark:a1_mark")         # do mundo atual, não alcançado

    walk_on @user, 0, 1

    assert_equal %w[ phase:primeiros_passos week:primeiros_passos:1 ], @user.celebrations.order(:id).pluck(:key)
  end

  test "título não alcançado é esquecido, para ser comemorado de novo" do
    @user.celebrations.create!(key: "title:andarilho")

    @user.forget_unreached_celebrations

    assert_not @user.celebrations.exists?(key: "title:andarilho")
  end

  test "chefe que apareceu vem antes da insígnia" do
    walk_on @user, 1, 60                          # fim da região no mapa
    travel_to Date.new(2030, 1, 21).noon
    @user.reload

    assert_equal %w[ boss:a2 region:alpha ], pending_places.last(2)
    assert_not_includes pending_places, "phase:a2"

    celebrate_all @user
    walk_on @user, 0, 12

    assert_equal %w[ phase:a2 ], pending_places
  end

  test "chefe já vencido vai direto para a vitória, sem aviso de que apareceu" do
    travel_to Date.new(2030, 1, 21).noon
    assert_equal %w[ boss:a2 ], pending_places

    feat = walk_on @user, 0, 12

    assert_includes pending_places, "phase:a2"
    assert_not_includes pending_places, "boss:a2"
    assert_includes @user.journey.achievement_keys, "boss:a2"

    feat.destroy
    assert_equal %w[ boss:a2 ], pending_places
  end

  test "diminuir os degraus esquece o chefe de escada" do
    travel_to Date.new(2030, 2, 6).noon
    walk_on @user, 2, 12                          # derruba a2
    climb_on @user, 1, 12                         # 12 × 50 × 0,17 = 102 m: derruba b1
    celebrate_all @user
    assert_includes @user.celebrations.pluck(:key), "phase:b1"

    @user.update!(stair_steps: 40)                # 12 × 40 × 0,17 = 81,6 m

    assert_not_includes @user.celebrations.pluck(:key), "phase:b1"
    assert_includes @user.pending_celebration_keys, "boss:b1"     # volta a esperar
    assert_includes @user.celebrations.pluck(:key), "phase:a2"
  end

  test "excluir a sessão de escada do feito esquece a insígnia" do
    travel_to Date.new(2030, 2, 6).noon
    session = climb_on @user, 1, 12
    celebrate_all @user
    assert_includes @user.celebrations.pluck(:key), "phase:b1"

    session.destroy

    assert_not_includes @user.celebrations.pluck(:key), "phase:b1"
    assert_includes @user.pending_celebration_keys, "boss:b1"     # volta a esperar
  end

  test "apagar a caminhada que fechava a semana esquece a celebração" do
    walk_on @user, 2, 2, minutes: 40
    closing = walk_on @user, 1, 2, minutes: 40
    walk_on @user, 0, 3
    assert_includes @user.pending_celebration_keys, "week:a2:1"
    celebrate_all @user

    closing.destroy

    assert_not_includes @user.journey.achievement_keys, "week:a2:1"
    assert_not_includes @user.celebrations.pluck(:key), "week:a2:1"
  end

  private
    def pending_places = @user.pending_celebration_keys.grep_v(/\Atitle:/)
end
