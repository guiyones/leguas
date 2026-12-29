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
    fresh = fresh_attributes(activities)
    manuals = closest_manuals(fresh)

    fresh.each do |attributes|
      manual = manuals[attributes[:strava_activity_id]]
      if manual && link(manual, attributes)
        linked << manual
      elsif (walk = save_new(attributes))
        imported << walk
      end
    end

    Result.new(linked:, imported:)
  end

  # O contrário de link: a manual volta a ser como era, e a atividade vira uma caminhada nova.
  def separate(walk, activity)
    attributes = self.class.attributes_for(activity)

    Walk.transaction do
      walk.update!(strava_activity_id: nil, strava_linked: false, trace: nil, **borrowed(walk, attributes))
      @user.walks.create!(attributes)
    end
  end

  private
    def fresh_attributes(activities)
      sorted(activities).uniq { it["id"] }.reject { skip?(it) }.map { self.class.attributes_for(it) }
    end

    def sorted(activities)
      activities.select { SPORT_TYPES.include?(it["sport_type"]) }.sort_by { [ it["start_date_local"], it["id"] ] }
    end

    def skip?(activity)
      activity["distance"].to_f <= 0 ||
        @user.walks.exists?(strava_activity_id: activity["id"]) ||
        @user.strava_ignored_activities.exists?(activity_id: activity["id"])
    end

    # Os pares do mesmo dia, dentro da tolerância, do km mais próximo ao mais distante. Cada
    # atividade fica com uma manual só, e cada manual com uma atividade só.
    def closest_manuals(fresh)
      pairs = fresh.flat_map { |attributes| similar_manuals(attributes).map { |manual| [ attributes, manual ] } }

      pairs.sort_by.with_index { |(attributes, manual), index| [ (manual.km - attributes[:km]).abs, index ] }
        .each_with_object({}) do |(attributes, manual), chosen|
          id = attributes[:strava_activity_id]
          chosen[id] = manual unless chosen.key?(id) || chosen.value?(manual)
        end
    end

    def similar_manuals(attributes)
      @user.walks.where(walked_on: attributes[:walked_on], strava_activity_id: nil).order(:id)
        .select { similar?(it.km, attributes[:km]) }
    end

    def similar?(a, b)
      (a - b).abs / [ a, b ].max <= MATCH_TOLERANCE
    end

    # Só preenche o que a manual não tem. Km, nota e rota ficam como estão.
    def link(walk, attributes)
      walk.strava_activity_id = attributes[:strava_activity_id]
      walk.strava_linked = true
      %i[ duration_s elevation_gain_m trace ].each { walk[it] = attributes[it] if walk[it].nil? }
      walk.save
    rescue ActiveRecord::RecordNotUnique
      false
    end

    # O tempo e a subida que vieram da atividade. Os diferentes dela foram digitados e ficam.
    def borrowed(walk, attributes)
      attributes.slice(:duration_s, :elevation_gain_m).select { |name, value| walk[name] == value }.transform_values { nil }
    end

    def save_new(attributes)
      walk = @user.walks.build(attributes)
      walk if walk.save
    rescue ActiveRecord::RecordNotUnique
      nil
    end
end
