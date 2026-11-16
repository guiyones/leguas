# Atividade do Strava que o jogador apagou do Léguas. A busca não a traz de volta.
class Strava::IgnoredActivity < ApplicationRecord
  belongs_to :user
end
