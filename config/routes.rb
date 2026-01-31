Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Webhook endpoint for dispute lifecycle events
  namespace :webhooks do
    resources :disputes, only: :create
  end

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "admin/disputes#index"

  # Authentication routes
  get "/login", to: "sessions#new", as: :login
  post "/login", to: "sessions#create"
  delete "/logout", to: "sessions#destroy", as: :logout

  # Admin namespace (will contain disputes, reports, etc.)
  namespace :admin do
    resources :disputes, only: [:index, :show] do
      member do
        patch :update_status
        post :add_evidence
      end
    end

    # Reporting endpoints
    get "reports/daily_dispute_volume", to: "reports#daily_dispute_volume", as: :daily_dispute_volume_report
    get "reports/time_to_decision", to: "reports#time_to_decision", as: :time_to_decision_report
  end
end
