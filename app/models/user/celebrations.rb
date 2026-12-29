module User::Celebrations
  extend ActiveSupport::Concern

  included do
    has_many :celebrations, dependent: :destroy
  end

  def pending_achievements
    keys = journey.achievement_keys - celebrations.pluck(:key)
    achievements = keys.filter_map { Achievement.find(it) }.group_by(&:kind)
    Achievement::KINDS.flat_map { achievements.fetch(it, []) }
  end

  # Only the pending ones: whatever was reached after the page opened still gets its own celebration.
  def celebrate(keys)
    pending_achievements.map(&:key).intersection(Array(keys)).each { celebrations.create_or_find_by!(key: it) }
  end

  # Keys from another world, and the kinds no longer celebrated, stay.
  def forget_unreached_celebrations
    unreached_keys = celebrations.pluck(:key) - journey.achievement_keys
    celebrations.where(key: unreached_keys.select { Achievement.find(it) }).delete_all
  end
end
