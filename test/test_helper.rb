ENV["RAILS_ENV"] ||= "test"
# Registers the GitHub OmniAuth strategy (it is only added when configured).
ENV["GITHUB_CLIENT_ID"] ||= "test-github-id"
ENV["GITHUB_CLIENT_SECRET"] ||= "test-github-secret"
require_relative "../config/environment"
require "rails/test_help"

OmniAuth.config.test_mode = true

module PlatformHelpers
  def create_user(email: "user@example.com", password: "secret-password")
    User.create!(name: "Test", email: email, password: password)
  end

  def create_account(user, platform_key, **attrs)
    Account.create!({
      user: user,
      platform: Platform.for(platform_key),
      platform_user_id: "uid-#{platform_key}-#{SecureRandom.hex(3)}",
      username: "#{platform_key}_user",
      access_token: "token-#{platform_key}"
    }.merge(attrs))
  end

  # Replaces the network with Faraday test stubs for the duration of the block.
  def stub_http
    stubs = Faraday::Adapter::Test::Stubs.new
    Http.test_stubs = stubs
    yield stubs
  ensure
    Http.test_stubs = nil
  end

  def json_response(body)
    [ 200, { "Content-Type" => "application/json" }, body.to_json ]
  end

  def with_env(vars)
    old = vars.keys.index_with { |k| ENV[k] }
    vars.each { |k, v| ENV[k] = v }
    yield
  ensure
    old.each { |k, v| ENV[k] = v }
  end
end

class ActiveSupport::TestCase
  include PlatformHelpers
  parallelize(workers: 1)
end

class ActionDispatch::IntegrationTest
  include PlatformHelpers

  def log_in(user, password: "secret-password")
    post "/api/v1/session", params: { email: user.email, password: password }, as: :json
    assert_response :created
  end
end
