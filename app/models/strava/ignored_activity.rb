# Atividade do Strava que o jogador apagou do Rumo. A busca não a traz de volta.
class Strava::IgnoredActivity < ApplicationRecord
  belongs_to :user
end
