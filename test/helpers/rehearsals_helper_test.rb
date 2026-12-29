require "test_helper"

class RehearsalsHelperTest < ActionView::TestCase
  include DatesHelper, StatHelper

  setup { @user = users(:viajante) }

  # No mundo pequeno: a semana 3, de 21/1, pede 2 caminhadas de 40 min e longa de 3 km, e o ensaio, 12 km.

  test "semana comum fica só com o contorno até sair o carimbo" do
    play_test_world on: "2030-01-13"
    assert_equal :plain, symbol_of(1)

    walk_twice_on Date.new(2030, 1, 8)
    walk_on @user, 3, on: Date.new(2030, 1, 12)
    assert_equal :stamped, symbol_of(1)
  end

  test "semana de ensaio sem nada feito" do
    play_test_world on: "2030-01-23"

    assert_equal :rehearsal, symbol_of(3)
  end

  test "semana feita com o ensaio à espera, que sai depois" do
    play_test_world on: "2030-01-30"
    walk_twice_on Date.new(2030, 1, 21)
    walk_on @user, 3, on: Date.new(2030, 1, 26)
    assert_equal :rehearsal_waiting, symbol_of(3)

    walk_on @user, 12, on: Date.new(2030, 1, 29)
    assert_equal :rehearsal_done, symbol_of(3)
  end

  test "terminada a peregrinação, o ensaio que faltou não espera mais" do
    play_test_world on: "2030-03-31"
    assert_equal "semana de ensaio, com carimbo, o ensaio espera", week_symbol_text(World.current.weeks.third, :rehearsal_waiting)

    travel_to Date.new(2030, 4, 1).noon
    assert_equal "semana de ensaio, com carimbo", week_symbol_text(World.current.weeks.third, :rehearsal_waiting)
  end

  test "só o ensaio cumprido, sem o resto da semana" do
    play_test_world on: "2030-01-26"
    walk_on @user, 12, on: Date.new(2030, 1, 26)

    assert_equal :rehearsal_only, symbol_of(3)
  end

  # Com o mundo de verdade: os ensaios das semanas 3 (12 km) e 7 (16 km).

  test "ensaio antes da semana dele" do
    travel_to Date.new(2027, 2, 8).noon

    assert_equal "Semana 7, a partir de 15/2: 16 km numa caminhada.", line_of("ate_ouro_fino")
    assert_equal "Próximo ensaio", title_of("ate_ouro_fino")
  end

  test "ensaio valendo e dentro do sugerido" do
    travel_to Date.new(2027, 2, 15).noon
    walk_on @user, 14, on: Date.new(2027, 2, 6)   # teto 16,1 → 16

    assert_equal "16 km numa caminhada.", line_of("ate_ouro_fino")
    assert_equal "Ensaio desta semana", title_of("ate_ouro_fino")
  end

  test "ensaio acima do sugerido espera" do
    travel_to Date.new(2027, 2, 15).noon
    walk_on @user, 11.5, on: Date.new(2027, 2, 6)

    assert_equal "16 km numa caminhada. O sugerido para você é 13 km. Ele espera.", line_of("ate_ouro_fino")
  end

  test "ensaio cumprido" do
    travel_to Date.new(2027, 2, 22).noon
    walk_on @user, 16, on: Date.new(2027, 2, 20)

    assert_equal "Cumprido em 20/2.", line_of("ate_ouro_fino")
    assert_equal "Ensaio da semana 7", title_of("ate_ouro_fino")
  end

  test "ensaio de um trecho que já passou" do
    travel_to Date.new(2027, 2, 15).noon
    walk_on @user, 11.5, on: Date.new(2027, 2, 6)

    assert_equal "12 km numa caminhada. Ainda dá para cumprir, sem prazo.", line_of("ate_andradas")
    assert_equal "Ensaio da semana 3", title_of("ate_andradas")
  end

  test "ensaio atrasado e acima do sugerido também espera" do
    travel_to Date.new(2027, 2, 15).noon
    walk_on @user, 9.5, on: Date.new(2027, 2, 6)   # teto 10,925 → 11

    assert_equal "12 km numa caminhada. O sugerido para você é 11 km. Ele espera.", line_of("ate_andradas")
  end

  test "os ensaios da tela: o do trecho atual e, abaixo, os atrasados" do
    travel_to Date.new(2027, 3, 1).noon
    assert_equal %w[ ate_tocos_do_moji ate_andradas ate_ouro_fino ], journey.rehearsals.map(&:key)

    travel_to Date.new(2027, 5, 1).noon
    assert_equal %w[ ate_consolacao ate_andradas ate_ouro_fino ate_tocos_do_moji ], journey.rehearsals.map(&:key)
  end

  test "da largada em diante a tela não lista ensaio, e um dia da viagem com os km ainda o cumpre" do
    travel_to Date.new(2027, 5, 2).noon
    assert_empty journey.rehearsals
    assert_equal :rehearsal, symbol_of(15)

    walk_on @user, 28, on: Date.new(2027, 5, 2)
    assert_empty journey.rehearsals
    assert_equal Date.new(2027, 5, 2), journey.boss_defeated_on(World.current.phase("ate_consolacao"))
    assert_equal :rehearsal_only, symbol_of(15)
  end

  test "na viagem a linha do ensaio que faltou só diz o que ele era" do
    travel_to Date.new(2027, 5, 2).noon
    assert_equal "12 km numa caminhada.", line_of("ate_andradas")

    walk_on @user, 28, on: Date.new(2027, 5, 2)
    assert_equal "Cumprido em 2/5.", line_of("ate_andradas")
  end

  test "na Credencial, a linha do ensaio por vir, do que já vale, do que espera e do cumprido" do
    travel_to Date.new(2027, 2, 15).noon
    walk_on @user, 11.5, on: Date.new(2027, 2, 6)

    assert_equal "A partir de 15/3.", credential_line_of("ate_tocos_do_moji")
    assert_equal "Ainda dá para cumprir, sem prazo.", credential_line_of("ate_andradas")
    assert_equal "O sugerido para você é 13 km. Ele espera.", credential_line_of("ate_ouro_fino")

    walk_on @user, 14, on: Date.new(2027, 2, 14)
    assert_equal "Ensaio de 12 km. Cumprido em 14/2.", credential_line_of("ate_andradas")
    assert_equal "Ainda dá para cumprir, sem prazo.", credential_line_of("ate_ouro_fino")
  end

  test "na viagem a Credencial só diz o que era o ensaio que faltou" do
    travel_to Date.new(2027, 5, 2).noon

    assert_equal "28 km numa caminhada.", credential_line_of("ate_consolacao")
  end

  private
    def credential_line_of(key) = credential_rehearsal_line(journey, World.current.phase(key))
    def journey = User::Journey.new(@user.reload, world: World.current)
    def symbol_of(number) = week_symbol(journey, World.current.weeks[number - 1])
    def line_of(key) = rehearsal_line(journey, World.current.phase(key))
    def title_of(key) = rehearsal_title(journey, World.current.phase(key))

    def walk_twice_on(date)
      2.times { walk_on @user, 1, on: date + it, minutes: 45 }
    end
end
