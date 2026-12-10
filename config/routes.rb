Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  # --- Connecting platform accounts (browser redirects, not JSON) ---
  # Instagram and TikTok have their own controllers; the routes must come
  # before the generic OmniAuth callback.
  get "/auth/instagram", to: "instagram_auth#start", as: :instagram_auth
  get "/auth/instagram/callback", to: "instagram_auth#callback"
  get "/auth/tiktok", to: "tiktok_auth#start", as: :tiktok_auth
  get "/auth/tiktok/callback", to: "tiktok_auth#callback"
  # /auth/google_oauth2, /auth/twitch and /auth/github are handled by OmniAuth.
  match "/auth/:provider/callback", to: "omniauth_callbacks#create", via: %i[get post]
  get "/auth/failure", to: "omniauth_callbacks#failure"
  # Only reached when the OmniAuth strategy is not registered (no credentials set).
  get "/auth/:provider", to: "omniauth_callbacks#not_configured"

  namespace :api do
    namespace :v1 do
      resource :session, only: %i[show create destroy]
      resources :registrations, only: :create
      get "dashboard", to: "dashboard#index"

      resources :accounts, only: %i[index show destroy] do
        post :sync, on: :member
        post :sync, on: :collection, action: :sync_all
      end
    end
  end
end
