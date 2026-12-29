ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

Dir[Rails.root.join("test/support/**/*.rb")].sort.each { require it }

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
    # O que World.current= e World.all= trocam é a lista de mundos: é ela que volta ao que era,
    # e o mundo do momento segue escolhido pela data.
    setup { @worlds_before_test = World.all }
    teardown { World.all = @worlds_before_test }

    def with_world(world)
      previous = World.all
      World.current = world
      yield
    ensure
      World.all = previous
    end

    def log_walks(user, *kms)
      kms.each_with_index { |km, days_ago| user.walks.create!(km: km, walked_on: Date.current - days_ago) }
    end

    # O dia vem de days_ago ou de uma data em on: walk_on(user, 2, 5) ou walk_on(user, 5, on: date).
    def walk_on(user, days_ago = nil, km, on: nil, load_kg: nil, minutes: nil)
      user.walks.new(km: km, walked_on: day_from(days_ago, on), load_kg: load_kg, duration_s: (minutes * 60 if minutes)).tap { it.save!(validate: false) }
    end

    def climb_on(user, days_ago = nil, climbs, on: nil, load_kg: nil)
      user.stair_sessions.new(climbs: climbs, climbed_on: day_from(days_ago, on), load_kg: load_kg).tap { it.save!(validate: false) }
    end

    # Percorre o mundo inteiro pelo calendário e deixa o relógio no último dia: no treino, 10 km
    # por dia até o fim da região; na viagem, os km de cada dia. Depois, o feito de cada chefe que já apareceu.
    def travel_whole_world(user, world: World.current)
      user.update!(stair_steps: 100)   # 17 m por subida
      last_day = world.regions.map { cross_region(user, it) }.last
      travel_to last_day.noon
    end

    # Dá por vistas as comemorações pendentes, menos a que o teste quer abrir.
    def celebrate_all(user, except: nil)
      user.celebrate(user.reload.pending_achievements.map(&:key).excluding(*except))
    end

    # O que o bloco escreveu no log.
    def capture_log
      output = StringIO.new
      logger = Logger.new(output)
      Rails.logger.broadcast_to logger
      yield
      output.string
    ensure
      Rails.logger.stop_broadcasting_to logger
    end

    # Joga o resto do teste no mundo pequeno, com o relógio na data.
    def play_test_world(on:)
      World.current = test_world
      travel_to Date.parse(on).noon
    end

    # Com as duas peregrinações pequenas: a de test/world, até 31/3/2030, e a de test/world_next,
    # de 15/4 a 1/5.
    def play_two_test_worlds(on:)
      World.all = [ test_world, next_test_world ]
      travel_to Date.parse(on).noon
    end

    private
      # Private so Minitest doesn't auto-discover this as a test case
      # (it grabs public instance methods matching /^test_/).
      def test_world
        World.load(Rails.root.join("test/world"))
      end

      def next_test_world
        World.load(Rails.root.join("test/world_next"))
      end

      # O YAML de uma região do mundo pequeno, para o teste mudar antes de montar o mundo.
      def world_data(file)
        YAML.load_file(Rails.root.join("test/world/#{file}.yml"), permitted_classes: [ Date ])
      end

      def day_from(days_ago, on)
        if on.nil? && days_ago.nil?
          raise ArgumentError, "diga o dia: days_ago antes da quantidade ou on: com a data"
        end

        on || Date.current - days_ago
      end

      def cross_region(user, region)
        kms = region.trip? ? region.phases.map(&:km) : training_kms(region)
        kms.each_with_index { |km, index| walk_on user, km, on: region.starts_on + index }
        day = region.starts_on + kms.size

        region.phases.filter_map(&:boss).each do |boss|
          day = perform_feat(user, boss, from: [ day, boss.appears_on ].max)
        end

        day - 1
      end

      def training_kms(region)
        full_days, rest = (region.planned_km || region.km).divmod(10)
        [ 10 ] * full_days + [ rest ].select(&:positive?)
      end

      # Devolve o primeiro dia livre depois do feito.
      def perform_feat(user, boss, from:)
        case boss.kind
        when "distance", "distance_with_load"
          walk_on user, boss.km, on: from, load_kg: boss.load_kg
          from + 1
        when "climb", "climb_with_load"
          climb_on user, (boss.climb_m / 17).ceil, on: from, load_kg: boss.load_kg
          from + 1
        when "consecutive_days"
          boss.days.times { walk_on user, (boss.km / boss.days).ceil, on: from + it, load_kg: boss.load_kg }
          from + boss.days
        end
      end
  end
end

require_relative "test_helpers/session_test_helper"

class ActionDispatch::IntegrationTest
  include SessionTestHelper
end
