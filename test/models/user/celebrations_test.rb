require "test_helper"

class User::CelebrationsTest < ActiveSupport::TestCase
  OLD_KEYS = %w[ boss:a2 title:andarilho region:alpha phase:a1 ].freeze

  setup do
    play_test_world on: "2030-01-10"
    @user = users(:viajante)
  end

  test "pendentes vêm em ordem: certificado, ensaios, semanas e cidades" do
    travel_whole_world @user
    2.times { walk_on @user, 1, on: Date.new(2030, 1, 15), minutes: 40 }   # fecham a semana 2 da região, a 1 já tem a longa
    2.times { walk_on @user, 1, on: Date.new(2030, 1, 8), minutes: 40 }

    assert_equal %w[ region:beta phase:a2 phase:b1 phase:b2 week:a2:1 landmark:a1_mark landmark:a2_mark landmark:b2_mark ], pending
  end

  test "fim do treino e trecho sem ensaio não fazem festa" do
    walk_on @user, 60, on: Date.new(2030, 1, 10)
    travel_to Date.new(2030, 1, 21).noon
    @user.reload

    %w[ region:alpha phase:a1 ].each { assert_includes @user.journey.achievement_keys, it }
    assert_equal %w[ landmark:a1_mark landmark:a2_mark ], pending
  end

  test "comemorações antigas ficam no banco depois de salvar e de apagar uma caminhada" do
    OLD_KEYS.each { @user.celebrations.create!(key: it) }

    walk = @user.walks.create!(km: 1, walked_on: Date.current)
    assert_empty @user.journey.achievement_keys & OLD_KEYS
    assert_equal OLD_KEYS, @user.celebrations.order(:id).pluck(:key)

    walk.destroy
    assert_equal OLD_KEYS, @user.celebrations.order(:id).pluck(:key)
  end

  test "quem já comemorou não festeja de novo" do
    travel_whole_world @user
    @user.reload
    pending.each { @user.celebrations.create!(key: it) }

    assert_empty @user.pending_achievements
  end

  test "celebrar marca todas as chaves dadas e é idempotente" do
    log_walks @user, 60

    2.times { @user.celebrate(%w[ landmark:a1_mark landmark:a2_mark ]) }

    assert_empty pending
    assert_equal 2, @user.celebrations.count
  end

  test "celebrar ignora chave que não está pendente" do
    log_walks @user, 20

    @user.celebrate([ "landmark:a2_mark", "phase:a1", "qualquer coisa", nil ])
    @user.celebrate(nil)

    assert_empty @user.celebrations
    assert_equal %w[ landmark:a1_mark ], pending
  end

  test "editar caminhada esquece conquistas que deixaram de valer" do
    log_walks @user, 60
    celebrate_all @user

    @user.walks.first.update!(km: 10)

    assert_equal %w[ landmark:a1_mark ], @user.celebrations.pluck(:key)
  end

  test "apagar a caminhada e refazer o feito festeja de novo" do
    log_walks @user, 20
    celebrate_all @user
    assert_empty pending

    @user.walks.first.destroy
    log_walks @user, 20

    assert_equal %w[ landmark:a1_mark ], pending
  end

  test "salvar caminhada não apaga comemoração de outro mundo" do
    @user.celebrations.create!(key: "phase:primeiros_passos")   # do Vento Austral
    @user.celebrations.create!(key: "week:primeiros_passos:1")
    @user.celebrations.create!(key: "landmark:a1_mark")         # do mundo atual, não alcançado

    walk_on @user, 0, 1

    assert_equal %w[ phase:primeiros_passos week:primeiros_passos:1 ], @user.celebrations.order(:id).pluck(:key)
  end

  test "salvar e apagar caminhada na próxima não apaga comemoração da terminada" do
    play_two_test_worlds on: "2030-04-20"
    walk_on @user, 70, on: Date.new(2030, 2, 5)
    finished_keys = @user.journey(world: World.finished.sole).achievement_keys.select { Achievement.find(it, world: World.finished.sole) }
    assert_equal %w[ phase:a2 landmark:b2_mark region:beta ].sort, finished_keys.sort
    finished_keys.each { @user.celebrations.create!(key: it) }

    walk = @user.walks.create!(km: 5, walked_on: Date.current)
    assert_equal %w[ landmark:c1_mark ], pending
    celebrate_all @user
    walk.destroy

    assert_equal finished_keys, @user.celebrations.order(:id).pluck(:key)
  end

  test "diminuir os degraus esquece o ensaio de escada" do
    travel_to Date.new(2030, 2, 6).noon
    walk_on @user, 2, 12                          # cumpre a2
    climb_on @user, 1, 12                         # 12 × 50 × 0,17 = 102 m: cumpre b1
    celebrate_all @user
    assert_includes @user.celebrations.pluck(:key), "phase:b1"

    @user.update!(stair_steps: 40)                # 12 × 40 × 0,17 = 81,6 m

    assert_not_includes @user.celebrations.pluck(:key), "phase:b1"
    assert_includes @user.celebrations.pluck(:key), "phase:a2"
  end

  test "excluir a sessão de escada do feito esquece a insígnia" do
    travel_to Date.new(2030, 2, 6).noon
    session = climb_on @user, 1, 12
    celebrate_all @user
    assert_includes @user.celebrations.pluck(:key), "phase:b1"

    session.destroy

    assert_not_includes @user.celebrations.pluck(:key), "phase:b1"
  end

  test "apagar a caminhada que fechava a semana esquece a celebração" do
    walk_on @user, 2, 2, minutes: 40
    closing = walk_on @user, 1, 2, minutes: 40
    walk_on @user, 0, 3
    assert_includes pending, "week:a2:1"
    celebrate_all @user

    closing.destroy

    assert_not_includes @user.journey.achievement_keys, "week:a2:1"
    assert_not_includes @user.celebrations.pluck(:key), "week:a2:1"
  end

  private
    def pending = @user.pending_achievements.map(&:key)
end
