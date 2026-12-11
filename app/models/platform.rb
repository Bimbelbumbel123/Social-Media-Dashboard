class Platform < ApplicationRecord
  # Every platform the dashboard can connect to.
  #   name:          display name
  #   color:         brand color used by the frontend
  #   connect_path:  backend path that starts the OAuth flow
  #   env:           environment variables that must be set for the platform to work
  CATALOG = {
    "youtube" => {
      name: "YouTube", color: "#E5251B",
      connect_path: "/auth/google_oauth2",
      env: %w[GOOGLE_CLIENT_ID GOOGLE_CLIENT_SECRET]
    },
    "instagram" => {
      name: "Instagram", color: "#C1358F",
      connect_path: "/auth/instagram",
      env: %w[INSTAGRAM_CLIENT_ID INSTAGRAM_CLIENT_SECRET INSTAGRAM_CONFIG_ID]
    },
    "tiktok" => {
      name: "TikTok", color: "#0E8F9A",
      connect_path: "/auth/tiktok",
      env: %w[TIKTOK_CLIENT_KEY TIKTOK_CLIENT_SECRET]
    },
    "twitch" => {
      name: "Twitch", color: "#7B4FE0",
      connect_path: "/auth/twitch",
      env: %w[TWITCH_CLIENT_ID TWITCH_CLIENT_SECRET]
    },
    "github" => {
      name: "GitHub", color: "#57606A",
      connect_path: "/auth/github",
      env: %w[GITHUB_CLIENT_ID GITHUB_CLIENT_SECRET]
    }
  }.freeze

  # OmniAuth provider name => platform key
  OMNIAUTH_PROVIDERS = {
    "google_oauth2" => "youtube",
    "twitch" => "twitch",
    "github" => "github"
  }.freeze

  has_many :accounts, dependent: :destroy

  validates :key, presence: true, uniqueness: true, inclusion: { in: CATALOG.keys }
  validates :platform_name, presence: true

  def self.for(key)
    info = CATALOG.fetch(key.to_s)
    find_or_create_by!(key: key.to_s) do |platform|
      platform.platform_name = info[:name]
      platform.color = info[:color]
    end
  end

  def self.configured?(key)
    CATALOG.fetch(key.to_s)[:env].all? { |var| ENV[var].present? }
  end

  def name
    platform_name
  end
end
