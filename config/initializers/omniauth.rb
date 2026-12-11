# YouTube (Google), Twitch and GitHub use OmniAuth strategies.
# Instagram and TikTok are handled by InstagramAuthController and TiktokAuthController.
#
# A strategy is only registered when its credentials are set; otherwise
# /auth/<provider> falls through to OmniauthCallbacksController#not_configured.
# (Same variables as Platform::CATALOG; app classes are not autoloaded this early.)
configured = ->(*vars) { vars.all? { |var| ENV[var].present? } }

Rails.application.config.middleware.use OmniAuth::Builder do
  if configured.call("GOOGLE_CLIENT_ID", "GOOGLE_CLIENT_SECRET")
    provider :google_oauth2,
             ENV["GOOGLE_CLIENT_ID"],
             ENV["GOOGLE_CLIENT_SECRET"],
             scope: "email,profile,https://www.googleapis.com/auth/youtube.readonly",
             access_type: "offline",
             prompt: "consent",
             skip_jwt: true
  end

  if configured.call("TWITCH_CLIENT_ID", "TWITCH_CLIENT_SECRET")
    provider :twitch,
             ENV["TWITCH_CLIENT_ID"],
             ENV["TWITCH_CLIENT_SECRET"],
             scope: "user:read:email moderator:read:followers"
  end

  if configured.call("GITHUB_CLIENT_ID", "GITHUB_CLIENT_SECRET")
    provider :github,
             ENV["GITHUB_CLIENT_ID"],
             ENV["GITHUB_CLIENT_SECRET"],
             scope: "read:user"
  end
end

# The connect buttons are plain links (GET). The OAuth "state" parameter still
# protects the callback, and the callback only links accounts for the user
# that is logged in.
# Build callback URLs from FRONTEND_URL (the Angular dev server proxies /auth to
# Rails), e.g. http://localhost:4200/auth/github/callback or the HTTPS tunnel URL.
OmniAuth.config.full_host = Rails.application.config.x.frontend_url

OmniAuth.config.allowed_request_methods = %i[get post]
OmniAuth.config.silence_get_warning = true
# Send failures to OmniauthCallbacksController#failure instead of raising in development.
OmniAuth.config.failure_raise_out_environments = []
OmniAuth.config.logger = Rails.logger
