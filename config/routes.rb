Rails.application.routes.draw do
  root "dashboards#show"

  resource :session, only: %i[ new destroy ]
  resources :auth_tokens, only: :create
  namespace :auth_tokens do
    resource :validations, only: %i[ new create ]
  end

  resource :traveler, only: %i[ new create ]
  resource :profile, only: %i[ edit update ]

  resources :walks do
    resource :separation, only: :create, module: :walks
  end
  resources :routes, except: :show
  resources :stair_sessions, except: %i[ index show ]
  resource :celebration, only: %i[ show create ]
  resource :dashboard, only: :show
  resource :journal, only: :show
  resource :map, only: :show
  resource :menu, only: :show
  resource :trophies, only: :show

  namespace :strava do
    resource :connection, only: %i[ new update destroy ]
    resource :authorization, only: :show
    resource :sync, only: :create
  end

  # A tela Fase saiu: quem guardou o endereço dela cai no Caminho, que pede o login. Sem helper.
  get "phase", to: redirect("/map"), as: nil

  get "up" => "rails/health#show", as: :rails_health_check
end
