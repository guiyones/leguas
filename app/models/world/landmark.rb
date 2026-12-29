class World::Landmark
  XP = 25

  attr_reader :key, :name, :arrival, :story, :recommended, :sleep, :support, :altitude, :at_km, :phase

  def initialize(data, phase:)
    @key, @name, @story = data.values_at("key", "name", "story")
    @arrival = data.fetch("arrival", "a #{name}")
    @recommended, @sleep, @support, @altitude = data.values_at("recommended", "sleep", "support", "altitude")
    @at_km = BigDecimal(data.fetch("at_km").to_s)
    @phase = phase
  end

  def world_km = phase.start_km + at_km
  def xp = XP

  # "de Andradas", "da Barra": the article is the one the arrival has in its crase.
  def of_name = "#{arrival.start_with?("à ") ? "da" : "de"} #{name}"

  def milestone
    World::Milestone.new(key: "landmark:#{key}", kind: :landmark, at_km: world_km, xp: xp, subject: self)
  end
end
