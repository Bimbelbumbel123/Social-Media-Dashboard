require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_mailbox/engine"
require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"
require "sprockets/railtie"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module SocialMediaDashboard
  class Application < Rails::Application
    config.load_defaults 8.0

    config.autoload_lib(ignore: %w[assets tasks])

    # JSON API for the Angular frontend.
    config.api_only = true

    # API mode has no session middleware: the dashboard logs in with a session
    # cookie, and OmniAuth stores its OAuth state in the session.
    config.session_store :cookie_store, key: "_social_media_dashboard_session", same_site: :lax
    config.middleware.use ActionDispatch::Cookies
    config.middleware.use config.session_store, config.session_options

    # Where OAuth callbacks send the browser back to.
    config.x.frontend_url = ENV.fetch("FRONTEND_URL", "http://localhost:4200")
  end
end
