require "test_helper"

class StairSessionsControllerTest < ActionDispatch::IntegrationTest
  STEPS_NOTICE = "Conte da calçada ao topo, sem os patamares. O número vale para todas as subidas, também as já registradas."

  setup do
    play_test_world on: "2030-01-10"
    sign_in :viajante
  end

  test "formulário com atalhos, mochila e os degraus de agora" do
    get new_stair_session_url

    assert_response :success
    assert_select "input[name='stair_session[climbs]']"
    assert_select "input[name='stair_session[load_kg]']"
    assert_select "input[name='user[stair_steps]'][required][value='50']"
    assert_select ".caption", text: STEPS_NOTICE
    assert_no_match(/perfil/, css_select("main").text)
  end

  test "registrar escada avisa e volta pro início" do
    assert_difference -> { users(:viajante).stair_sessions.count }, 1 do
      post stair_sessions_url, params: { stair_session: { climbs: "12", climbed_on: Date.current.iso8601 } }
    end

    assert_redirected_to root_url
    assert_equal "Subida registrada.", flash[:notice]
  end

  test "quem ainda não disse os degraus registra com o campo vazio preenchido" do
    users(:viajante).update!(stair_steps: nil)

    get new_stair_session_url
    assert_select "input[name='user[stair_steps]']:not([value])"

    assert_difference -> { users(:viajante).stair_sessions.count }, 1 do
      post stair_sessions_url, params: { user: { stair_steps: "40" }, stair_session: climb }
    end
    assert_equal 40, users(:viajante).reload.stair_steps
  end

  test "sem os degraus, a primeira subida não é registrada e o erro aparece uma vez" do
    users(:viajante).update!(stair_steps: nil)

    assert_no_difference -> { StairSession.count } do
      post stair_sessions_url, params: { user: { stair_steps: "" }, stair_session: climb }
    end

    assert_response :unprocessable_entity
    assert_equal [ "Informe os degraus da sua escada antes de registrar subidas." ], css_select(".field-error").map(&:text)
  end

  test "registrar muda os degraus de quem já tinha" do
    post stair_sessions_url, params: { user: { stair_steps: "62" }, stair_session: climb }

    assert_redirected_to root_url
    assert_equal 62, users(:viajante).reload.stair_steps
    assert_equal 1, users(:viajante).stair_sessions.count
  end

  test "editar também mostra e muda os degraus" do
    session = users(:viajante).stair_sessions.create!(climbs: 3, climbed_on: Date.current)

    get edit_stair_session_url(session)
    assert_select "input[name='user[stair_steps]'][value='50']"
    assert_select ".caption", text: STEPS_NOTICE

    patch stair_session_url(session), params: { user: { stair_steps: "62" }, stair_session: { climbs: "4" } }

    assert_redirected_to walks_url
    assert_equal [ 62, 4 ], [ users(:viajante).reload.stair_steps, session.reload.climbs ]
  end

  test "degraus recusados não salvam a subida, nova ou editada" do
    session = users(:viajante).stair_sessions.create!(climbs: 3, climbed_on: Date.current)

    assert_no_difference -> { StairSession.count } do
      post stair_sessions_url, params: { user: { stair_steps: "5000" }, stair_session: climb }
    end
    assert_response :unprocessable_entity
    assert_select ".field-error", { count: 1, text: /Degraus/ }
    assert_select "input[name='user[stair_steps]'][value='5000']"

    patch stair_session_url(session), params: { user: { stair_steps: "5000" }, stair_session: { climbs: "4" } }
    assert_response :unprocessable_entity
    assert_equal [ 50, 3 ], [ users(:viajante).reload.stair_steps, session.reload.climbs ]
  end

  test "subida recusada não salva os degraus, nova ou editada" do
    session = users(:viajante).stair_sessions.create!(climbs: 3, climbed_on: Date.current)

    post stair_sessions_url, params: { user: { stair_steps: "62" }, stair_session: climb.merge(climbs: "0") }
    assert_response :unprocessable_entity

    patch stair_session_url(session), params: { user: { stair_steps: "62" }, stair_session: { climbs: "0" } }
    assert_response :unprocessable_entity
    assert_equal [ 50, 3 ], [ users(:viajante).reload.stair_steps, session.reload.climbs ]
  end

  test "não apaga os degraus de quem já registrou escada" do
    users(:viajante).stair_sessions.create!(climbs: 3, climbed_on: Date.current)

    assert_no_difference -> { StairSession.count } do
      post stair_sessions_url, params: { user: { stair_steps: "" }, stair_session: climb }
    end

    assert_response :unprocessable_entity
    assert_select ".field-error", { count: 1, text: /\ADegraus .*não podem sumir/ }
    assert_equal 50, users(:viajante).reload.stair_steps
  end

  test "sem o campo, os degraus ficam como estão" do
    assert_difference -> { users(:viajante).stair_sessions.count }, 1 do
      post stair_sessions_url, params: { stair_session: climb }
    end

    assert_equal 50, users(:viajante).reload.stair_steps
  end

  test "mais degraus que cumprem um ensaio de escada levam à festa" do
    travel_to Date.new(2030, 2, 6).noon
    sign_in :viajante
    user = users(:viajante)
    session = climb_on(user, 1, 11)                # 11 × 50 × 0,17 = 93,5 m; o Chefe B1 pede 100
    celebrate_all user

    patch stair_session_url(session), params: { user: { stair_steps: "60" }, stair_session: { climbs: "11" } }

    assert_redirected_to celebration_url
    assert_equal %w[ phase:b1 ], user.reload.pending_achievements.map(&:key)
  end

  test "parâmetro user solto não quebra o registro" do
    assert_difference -> { users(:viajante).stair_sessions.count }, 1 do
      post stair_sessions_url, params: { user: "x", stair_session: { climbs: "5", climbed_on: Date.current.iso8601 } }
    end

    assert_redirected_to root_url
  end

  test "editar e excluir" do
    session = users(:viajante).stair_sessions.create!(climbs: 3, climbed_on: Date.current)

    get edit_stair_session_url(session)
    assert_response :success

    patch stair_session_url(session), params: { stair_session: { climbs: "4", load_kg: "5,5" } }
    assert_redirected_to walks_url
    assert_equal 4, session.reload.climbs
    assert_equal 5.5, session.load_kg

    delete stair_session_url(session)
    assert_redirected_to walks_url
    assert_not StairSession.exists?(session.id)
  end

  test "a de fora da peregrinação volta às Outras caminhadas, editada ou excluída" do
    session = climb_on(users(:viajante), 3, on: Date.new(2030, 1, 6))

    patch stair_session_url(session), params: { stair_session: { climbs: "4" } }
    assert_redirected_to walks_url(others: 1)

    delete stair_session_url(session)
    assert_redirected_to walks_url(others: 1)
  end

  test "subidas inválidas re-renderizam com 422" do
    post stair_sessions_url, params: { stair_session: { climbs: "0", climbed_on: Date.current.iso8601 } }

    assert_response :unprocessable_entity
    assert_select ".field-error"
  end

  test "não mexe na escada de outro viajante" do
    other = users(:novato).tap { it.update!(stair_steps: 10) }.stair_sessions.create!(climbs: 1, climbed_on: Date.current)

    patch stair_session_url(other), params: { stair_session: { climbs: "9" } }

    assert_response :not_found
  end

  test "não abre nem exclui a escada de outro viajante" do
    other = users(:novato).tap { it.update!(stair_steps: 10) }.stair_sessions.create!(climbs: 1, climbed_on: Date.current)

    get edit_stair_session_url(other)
    assert_response :not_found

    assert_no_difference -> { StairSession.count } do
      delete stair_session_url(other)
    end
    assert_response :not_found
  end

  private
    def climb = { climbs: "5", climbed_on: Date.current.iso8601 }
end
