# Transforma atividades do Strava em caminhadas. Uma caminhada manual do mesmo
# dia, com km parecido, é completada em vez de duplicada.
class Strava::Importer
  Result = Data.define(:linked, :imported) do
    def self.none = new(linked: [], imported: [])

    def empty? = linked.empty? && imported.empty?
  end

  MATCH_TOLERANCE = 0.15
  SPORT_TYPES = %w[ Walk Hike ]

  def self.attributes_for(activity)
    {
      km: (activity["distance"] / 1000.0).round(2),
      walked_on: Date.parse(activity["start_date_local"][0, 10]),
      duration_s: activity["moving_time"],
      elevation_gain_m: activity["total_elevation_gain"].to_f.round,
      trace: Strava::Polyline.trace(activity.dig("map", "summary_polyline")),
      note: activity["name"].to_s.truncate(140),
      strava_activity_id: activity["id"]
    }
  end

  def initialize(user, client:)
    @user = user
    @client = client
  end

  def import(activities)
    linked, imported = [], []
    taken = Set.new

    sorted(activities).each do |activity|
      next if skip?(activity)

      attributes = self.class.attributes_for(activity)
      manual = best_manual(attributes, taken)
      if manual && link(manual, attributes)
        taken << manual.id
        linked << manual
      elsif (walk = save_new(attributes))
        imported << walk
      end
    end

    Result.new(linked:, imported:)
  end

  def import_separately(activity)
    @user.walks.create!(self.class.attributes_for(activity))
  end

  private
    def sorted(activities)
      activities.select { SPORT_TYPES.include?(it["sport_type"]) }.sort_by { [ it["start_date_local"], it["id"] ] }
    end

    def skip?(activity)
      activity["distance"].to_f <= 0 ||
        @user.walks.exists?(strava_activity_id: activity["id"]) ||
        @user.strava_ignored_activities.exists?(activity_id: activity["id"])
    end

    # A manual mais próxima em km, entre as que passam da tolerância.
    def best_manual(attributes, taken)
      @user.walks.where(walked_on: attributes[:walked_on], strava_activity_id: nil).where.not(id: taken.to_a)
        .select { similar?(it.km, attributes[:km]) }
        .min_by { (it.km - attributes[:km]).abs }
    end

    def similar?(a, b)
      (a - b).abs / [ a, b ].max <= MATCH_TOLERANCE
    end

    # Só preenche o que a manual não tem. Km, nota e rota ficam como estão.
    def link(walk, attributes)
      keys_before = achievement_keys
      walk.strava_activity_id = attributes[:strava_activity_id]
      walk.strava_linked = true
      %i[ duration_s elevation_gain_m trace ].each { walk[it] = attributes[it] if walk[it].nil? }
      walk.save.tap { |saved| write_back(walk, keys_before) if saved }
    rescue ActiveRecord::RecordNotUnique
      false
    end

    def save_new(attributes)
      keys_before = achievement_keys
      walk = @user.walks.build(attributes)
      if walk.save
        write_back(walk, keys_before)
        walk
      end
    rescue ActiveRecord::RecordNotUnique
      nil
    end

    def achievement_keys
      @user.journey.achievement_keys
    end

    # A linha é montada agora, com a jornada logo depois de salvar; o job só escreve.
    def write_back(walk, keys_before)
      return unless @user.strava_connection&.can_write?

      @user.forget_training_log
      line = Strava::GameLine.new(walk:, keys_before:, journey: @user.journey).to_s
      Strava::WriteBackJob.perform_later(@user, walk.strava_activity_id, line)
    end
end
