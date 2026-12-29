require "test_helper"

class Strava::ImporterTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @user = users(:viajante)
    @importer = Strava::Importer.new(@user, client: FakeStravaClient.new)
  end

  test "atividade vira caminhada com os dados do Strava" do
    result = @importer.import([ activity(id: 10, km: 3.55, date: Date.current - 1) ])
    walk = result.imported.first

    assert_equal 1, result.imported.size
    assert_equal 3.55, walk.km
    assert_equal 2331, walk.duration_s
    assert_equal 32, walk.elevation_gain_m
    assert_equal "Caminhada", walk.note
    assert_equal 10, walk.strava_activity_id
    assert_not walk.strava_linked?
    assert Route::Trace.valid?(walk.trace)
  end

  test "data vem da parte local, mesmo com Z" do
    Time.use_zone("America/Sao_Paulo") do
      data = activity(id: 10, km: 2, date: Date.current - 1).merge("start_date_local" => "#{(Date.current - 1).iso8601}T23:30:00Z")
      walk = @importer.import([ data ]).imported.first

      assert_equal Date.current - 1, walk.walked_on

      cedo = activity(id: 11, km: 2, date: Date.current - 1).merge("start_date_local" => "#{(Date.current - 1).iso8601}T01:00:00Z")
      assert_equal Date.current - 1, @importer.import([ cedo ]).imported.first.walked_on
    end
  end

  test "corrida e pedal são ignorados, trilha entra" do
    result = @importer.import([
      activity(id: 1, km: 5, date: Date.current, sport_type: "Run"),
      activity(id: 2, km: 5, date: Date.current, sport_type: "Ride"),
      activity(id: 3, km: 5, date: Date.current, sport_type: "Hike")
    ])

    assert_equal [ 3 ], result.imported.map(&:strava_activity_id)
  end

  test "liga à caminhada manual do mesmo dia com km parecido e preenche só o vazio" do
    manual = @user.walks.create!(km: 3.5, walked_on: Date.current - 1, note: "minha", trace: [ [ 0.1, 0.1 ], [ 0.9, 0.9 ] ])
    trace_antes = manual.trace

    assert_no_difference -> { @user.walks.count } do
      result = @importer.import([ activity(id: 10, km: 3.55, date: Date.current - 1) ])

      assert_equal [ manual ], result.linked
      assert_empty result.imported
    end

    manual.reload
    assert_equal 3.5, manual.km
    assert_equal "minha", manual.note
    assert_equal trace_antes, manual.trace
    assert_equal 10, manual.strava_activity_id
    assert manual.strava_linked?
    assert_equal 2331, manual.duration_s
    assert_equal 32, manual.elevation_gain_m
  end

  test "manual sem traçado ganha o traçado do Strava" do
    manual = @user.walks.create!(km: 3.5, walked_on: Date.current - 1)
    @importer.import([ activity(id: 10, km: 3.55, date: Date.current - 1) ])

    assert Route::Trace.valid?(manual.reload.trace)
  end

  test "diferença acima de 15% não liga" do
    @user.walks.create!(km: 3, walked_on: Date.current - 1)
    result = @importer.import([ activity(id: 10, km: 3.6, date: Date.current - 1) ])

    assert_empty result.linked
    assert_equal 2, @user.walks.count
  end

  test "duas atividades no mesmo dia e uma manual: a mais parecida liga, a outra entra" do
    manual = @user.walks.create!(km: 5, walked_on: Date.current - 1)
    result = @importer.import([
      activity(id: 1, km: 4.4, date: Date.current - 1),
      activity(id: 2, km: 5.0, date: Date.current - 1)
    ])

    assert_equal 2, manual.reload.strava_activity_id
    assert_equal [ 1 ], result.imported.map(&:strava_activity_id)
    assert_equal BigDecimal("9.4"), @user.walks.sum(:km)
  end

  test "uma atividade e duas manuais no mesmo dia: liga à de km mais próximo" do
    farther = @user.walks.create!(km: 4.5, walked_on: Date.current - 1)
    closest = @user.walks.create!(km: 5, walked_on: Date.current - 1)
    @importer.import([ activity(id: 1, km: 5.1, date: Date.current - 1) ])

    assert_equal 1, closest.reload.strava_activity_id
    assert_nil farther.reload.strava_activity_id
  end

  test "duas atividades e duas manuais: cada uma com a sua" do
    short = @user.walks.create!(km: 4.5, walked_on: Date.current - 1)
    long = @user.walks.create!(km: 5, walked_on: Date.current - 1)
    result = @importer.import([
      activity(id: 1, km: 4.9, date: Date.current - 1),
      activity(id: 2, km: 4.6, date: Date.current - 1)
    ])

    assert_equal [ 2, 1 ], [ short, long ].map { it.reload.strava_activity_id }
    assert_empty result.imported
  end

  test "cada manual liga a uma atividade só" do
    @user.walks.create!(km: 5, walked_on: Date.current - 1)
    result = @importer.import([
      activity(id: 1, km: 5.0, date: Date.current - 1),
      activity(id: 2, km: 5.1, date: Date.current - 1)
    ])

    assert_equal 1, result.linked.size
    assert_equal 1, result.imported.size
  end

  test "já importada ou ignorada não entra de novo" do
    lista = [ activity(id: 10, km: 2, date: Date.current) ]
    @importer.import(lista)

    assert_no_difference -> { @user.walks.count } do
      @importer.import(lista)
    end

    @user.strava_ignored_activities.create!(activity_id: 11)
    assert_no_difference -> { @user.walks.count } do
      @importer.import([ activity(id: 11, km: 2, date: Date.current) ])
    end
  end

  test "atividade velha ou acima do limite do dia é pulada, e as outras entram" do
    result = @importer.import([
      activity(id: 1, km: 3, date: Date.current - 10),
      activity(id: 2, km: 101, date: Date.current),
      activity(id: 3, km: 3, date: Date.current)
    ])

    assert_equal [ 3 ], result.imported.map(&:strava_activity_id)
  end

  test "distância zero é pulada" do
    assert_empty @importer.import([ activity(id: 1, km: 0, date: Date.current) ]).imported
  end

  test "a mesma atividade duas vezes na lista entra uma vez só" do
    manual = @user.walks.create!(km: 3.5, walked_on: Date.current - 1)
    result = @importer.import([ activity(id: 10, km: 3.55, date: Date.current - 1) ] * 2)

    assert_equal [ manual ], result.linked
    assert_empty result.imported
  end

  test "separar não tenta juntar de novo, nem com outra manual parecida" do
    @user.walks.create!(km: 3.5, walked_on: Date.current - 1)
    linked = linked_walk

    walk = @importer.separate(linked, activity(id: 10, km: 3.55, date: Date.current - 1))

    assert_equal 10, walk.strava_activity_id
    assert_nil linked.reload.strava_activity_id
    assert_equal 3, @user.walks.count
  end

  test "separar uma atividade inválida levanta e não desfaz nada" do
    linked = linked_walk

    assert_raises(ActiveRecord::RecordInvalid) do
      @importer.separate(linked, activity(id: 10, km: 3, date: Date.current - 10))
    end
    assert_equal 10, linked.reload.strava_activity_id
  end

  test "importar e ligar não agendam nada, nem numa conexão antiga com permissão de escrita" do
    @user.create_strava_connection!(athlete_id: 1, access_token: "a", refresh_token: "r", expires_at: 1.hour.from_now,
                                    scopes: "read,activity:read_all,activity:write")
    @user.walks.create!(km: 3.5, walked_on: Date.current - 1)

    assert_no_enqueued_jobs do
      result = @importer.import([ activity(id: 10, km: 3.55, date: Date.current - 1), activity(id: 11, km: 5, date: Date.current) ])

      assert_equal [ 10 ], result.linked.map(&:strava_activity_id)
      assert_equal [ 11 ], result.imported.map(&:strava_activity_id)
    end
  end

  private
    def linked_walk
      @user.walks.create!(km: 3.4, walked_on: Date.current - 1, strava_activity_id: 10, strava_linked: true)
    end

    def activity(id:, km:, date:, sport_type: "Walk", name: "Caminhada")
      { "id" => id, "sport_type" => sport_type, "name" => name, "distance" => km * 1000.0,
        "moving_time" => 2331, "total_elevation_gain" => 31.6,
        "start_date_local" => "#{date.iso8601}T07:10:00Z", "map" => { "summary_polyline" => "_p~iF~ps|U_ulLnnqC_mqNvxq`@" } }
    end
end
