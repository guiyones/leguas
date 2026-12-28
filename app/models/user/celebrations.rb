module User::Celebrations
  extend ActiveSupport::Concern

  included do
    has_many :celebrations, dependent: :destroy
  end

  # A boss already defeated goes straight to the victory, without announcing that it appeared.
  def pending_celebration_keys
    journey.achievement_keys - journey.defeated_boss_keys - celebrations.pluck(:key)
  end

  def next_celebration_key
    pending_celebration_keys.first
  end

  def celebrate(key)
    celebrations.create_or_find_by!(key: key)
  end

  # Keys from another world stay; titles exist in any world, so an unreached one is celebrated again.
  def forget_unreached_celebrations
    unreached_keys = celebrations.pluck(:key) - journey.achievement_keys
    celebrations.where(key: unreached_keys.select { Achievement.find(it) }).delete_all
  end
end
