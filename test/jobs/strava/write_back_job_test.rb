require "test_helper"

class Strava::WriteBackJobTest < ActiveJob::TestCase
  setup do
    @user = users(:viajante)
    @fake = FakeStravaClient.new(details: { 5 => { "description" => "Manhã boa" } })
    @previous = Strava::WriteBackJob.client
    Strava::WriteBackJob.client = @fake
  end

  teardown { Strava::WriteBackJob.client = @previous }

  test "escreve juntando com a descrição" do
    connect

    Strava::WriteBackJob.perform_now(@user, 5, "🥾 Léguas · x")

    assert_equal "Manhã boa\n\n🥾 Léguas · x", @fake.details[5]["description"]
  end

  test "sem escopo de escrita ou com interruptor desligado não chama o Strava" do
    connect(scopes: "activity:read_all")
    Strava::WriteBackJob.perform_now(@user, 5, "x")

    @user.strava_connection.update!(scopes: "activity:read_all,activity:write", write_back: false)
    Strava::WriteBackJob.perform_now(@user.reload, 5, "x")

    assert_empty @fake.calls
  end

  test "sem conexão não faz nada" do
    Strava::WriteBackJob.perform_now(@user, 5, "x")

    assert_empty @fake.calls
  end

  test "token recusado é descartado sem tentar de novo" do
    connect
    @fake.fetch_error = Strava::Unauthorized.new("nope")

    assert_nothing_raised { Strava::WriteBackJob.perform_now(@user, 5, "x") }
    assert_no_enqueued_jobs
  end

  private
    def connect(scopes: "activity:read_all,activity:write")
      @user.create_strava_connection!(athlete_id: 1, access_token: "a", refresh_token: "r", expires_at: 1.hour.from_now, scopes:)
    end
end
