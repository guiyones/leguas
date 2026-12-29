module User::Traveler
  extend ActiveSupport::Concern

  DAILY_GOALS = [ 2, 3, 5, 8 ].freeze

  included do
    with_options on: :traveler do
      validates :name, presence: true, length: { maximum: 20 }
      validates :daily_goal_km, inclusion: { in: DAILY_GOALS }
    end
  end

  # O nome salvo: um formulário recusado não muda quem já é viajante, nem cria um.
  def traveler?
    name_in_database.present?
  end
end
