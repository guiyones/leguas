class World
  class Invalid < StandardError; end

  PILGRIMAGES = Rails.root.join("config/world")

  # Nil num mundo sem peregrinação, como os montados nos testes.
  attr_reader :regions, :pilgrimage

  # O nome da pasta. Nil nos mundos montados nos testes.
  attr_reader :key

  class << self
    # Só nos testes. Com nil, voltam as peregrinações de verdade.
    attr_writer :all

    # Uma por pasta com pilgrimage.yml, em ordem de data. As de verdade ficam guardadas.
    def all(root: PILGRIMAGES)
      root == PILGRIMAGES ? @all ||= load_all(root) : load_all(root)
    end

    # Só nos testes: o mundo dado passa a ser o único.
    def current=(world)
      self.all = world && [ world ]
    end

    # A em curso, senão a próxima, senão a última terminada. Escolhida a cada chamada, porque muda com o dia.
    def current = all.find { !it.finished? } || all.last

    def finished = all.select(&:finished?)

    # Pela chave, o nome da pasta.
    def find(key) = all.find { it.key == key }

    # A peregrinação em que o dia conta, quando há uma.
    def on(date) = all.find { it.covers?(date) }

    def load(path)
      pilgrimage_file = File.join(path, "pilgrimage.yml")
      region_files = Dir[File.join(path, "*.yml")].sort - [ pilgrimage_file ]

      new(region_files.map { load_yaml(it) }, key: File.basename(path),
        pilgrimage: load_pilgrimage(pilgrimage_file, File.join(path, "altitude.json")))
    end

    private
      def load_all(root)
        Dir[File.join(root, "*/pilgrimage.yml")].map { load(File.dirname(it)) }.sort_by(&:starts_on).tap do |worlds|
          validate_keys_across(worlds)
          validate_dates_apart(worlds)
        end
      end

      # A chave de uma comemoração não diz de qual peregrinação ela é.
      def validate_keys_across(worlds)
        repeated = worlds.flat_map(&:keys).tally.select { |_, count| count > 1 }.keys

        if repeated.any?
          raise Invalid, "chaves repetidas entre peregrinações: #{repeated.join(", ")}"
        end
      end

      def validate_dates_apart(worlds)
        worlds.each_cons(2) do |earlier, later|
          if later.starts_on <= earlier.ends_on
            raise Invalid, "a peregrinação #{later.key} começa em #{later.starts_on}, mas #{earlier.key} só termina em #{earlier.ends_on}"
          end
        end
      end

      def load_yaml(file) = YAML.load_file(file, permitted_classes: [ Date ])

      def load_pilgrimage(file, altitude_file)
        if File.exist?(file)
          load_yaml(file).merge("altitudes" => load_altitudes(altitude_file))
        end
      end

      def load_altitudes(file)
        JSON.parse(File.read(file))
      rescue Errno::ENOENT
        raise Invalid, "peregrinação: falta o perfil de altitude, em #{file}"
      rescue JSON::ParserError => error
        raise Invalid, "peregrinação: #{file} não é um JSON válido: #{error.message}"
      end
  end

  def initialize(regions_data, key: nil, pilgrimage: nil)
    @key = key
    @regions = build_regions(regions_data)
    validate_unique_keys
    validate_calendar_order
    @pilgrimage = pilgrimage && Pilgrimage.new(pilgrimage, world: self)
    validate_weeks_fit
  end

  def phases = regions.flat_map(&:phases)
  def weeks = regions.flat_map(&:weeks)
  def landmarks = phases.flat_map(&:landmarks)
  def milestones = @milestones ||= regions.flat_map(&:milestones)
  def total_km = regions.last.end_km
  def starts_on = regions.first.starts_on

  # Nil sem peregrinação: o mundo não acaba.
  def ends_on = pilgrimage&.ends_on

  # Do dia seguinte ao último em diante.
  def finished? = ends_on.present? && Date.current > ends_on

  # Só o que se anda e se sobe nestes dias conta.
  def covers?(date) = (starts_on..ends_on).cover?(date)

  # Sem a da partida, que é "start" em todas as peregrinações.
  def keys = (regions + phases + landmarks).map(&:key)

  def start = regions.first.start
  def places = [ start, *landmarks ].compact
  def place(key) = places.find { it.key == key }

  def trip = regions.find(&:trip?)
  def phase(key) = phases.find { it.key == key }
  def landmark(key) = landmarks.find { it.key == key }
  def week(phase_key, number) = phase(phase_key)&.weeks&.find { it.number.to_s == number.to_s }

  # Depois do último dia, ainda a última região.
  def region_on(date) = regions.reverse.find { it.starts_on <= date }
  def week_on(date) = region_on(date)&.weeks&.find { it.covers?(date) }

  private
    def build_regions(regions_data)
      start_km = BigDecimal(0)

      regions_data.map.with_index(1) do |data, number|
        Region.new(data, world: self, number: number, start_km: start_km).tap { start_km = it.end_km }
      end
    end

    # A partida é uma cidade com chave própria, "start".
    def validate_unique_keys
      duplicated = (regions + phases + places).map(&:key).tally.select { |_, count| count > 1 }.keys

      if duplicated.any?
        raise Invalid, "chaves repetidas no mundo: #{duplicated.join(", ")}"
      end
    end

    def validate_calendar_order
      unless regions.map(&:starts_on).each_cons(2).all? { |earlier, later| earlier < later }
        raise Invalid, "as regiões precisam começar em ordem, uma depois da outra"
      end
    end

    # Sem peregrinação, a última região não tem fim.
    def validate_weeks_fit
      regions.select { it.ends_on && it.weeks.any? }.each do |region|
        last_week = region.weeks.last

        if last_week.starts_on > region.ends_on
          raise Invalid, "região #{region.key}: a semana #{last_week.region_number} começa em #{last_week.starts_on}, depois do fim dela, em #{region.ends_on}"
        end
      end
    end
end
