Rails.application.routes.draw do
  root "dashboards#show"

  resource :session, only: %i[ new destroy ]
  resources :auth_tokens, only: :create
  namespace :auth_tokens do
    resource :validations, only: %i[ new create ]
  end

  resource :traveler, only: %i[ new create ]
  resource :profile, only: :update

  resources :walks do
    resource :separation, only: :create, module: :walks
  end
  resources :routes, except: :show
  resources :stair_sessions, except: %i[ index show ]
  resource :celebration, only: %i[ show create ]
  resource :credential, only: :show do
    resource :certificate, only: :show, module: :credentials
  end
  resource :dashboard, only: :show
  resource :map, only: :show

  namespace :strava do
    resource :connection, only: %i[ new update destroy ]
    resource :authorization, only: :show
    resource :sync, only: :create
  end

  # As telas que saíram: quem guardou o endereço cai na que ficou no lugar, que pede o login. Sem helper.
  get "phase", to: redirect("/map"), as: nil
  get "journal", to: redirect("/credential"), as: nil
  get "trophies", to: redirect("/credential"), as: nil
  get "menu", to: redirect("/walks"), as: nil
  get "profile/edit", to: redirect("/walks"), as: nil

  get "up" => "rails/health#show", as: :rails_health_check
end
