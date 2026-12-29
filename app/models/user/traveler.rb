module User::Traveler
  extend ActiveSupport::Concern

  included do
    validates :name, presence: true, length: { maximum: 20 }, on: :traveler
  end

  # O nome salvo: um formulário recusado não muda quem já é viajante, nem cria um.
  def traveler?
    name_in_database.present?
  end
end
