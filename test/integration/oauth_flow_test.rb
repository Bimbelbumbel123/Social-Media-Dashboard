require "test_helper"

class OauthFlowTest < ActionDispatch::IntegrationTest
  FRONTEND = "http://localhost:4200/dashboard".freeze

  setup do
    @user = create_user
    OmniAuth.config.mock_auth[:github] = OmniAuth::AuthHash.new(
      provider: "github", uid: "4242",
      info: { nickname: "octo", name: "Octo Cat", image: "https://img/g.png" },
      credentials: { token: "gh-token", expires: false, scope: "read:user" }
    )
  end

  teardown { OmniAuth.config.mock_auth.delete(:github) }

  test "omniauth callback connects the account and syncs it" do
    log_in(@user)
    stub_http do |stubs|
      stubs.get("/user") { json_response(login: "octo", followers: 11, public_repos: 4) }
      get "/auth/github/callback"
    end

    assert_redirected_to "#{FRONTEND}?connected=github"
    account = @user.accounts.sole
    assert_equal "github", account.platform_key
    assert_equal "4242", account.platform_user_id
    assert_equal "gh-token", account.access_token
    assert_equal 11, account.stats.sole.followers
  end

  test "omniauth callback still connects when the first sync fails" do
    log_in(@user)
    stub_http do |stubs|
      stubs.get("/user") { [ 500, {}, "down" ] }
      get "/auth/github/callback"
    end
    assert_response :redirect
    assert_match "connected=github", response.location
    assert_match "error=", response.location
    assert_equal 1, @user.accounts.count
  end

  test "omniauth callback without login redirects with an error" do
    get "/auth/github/callback"
    assert_response :redirect
    assert_match "error=", response.location
    assert_equal 0, Account.count
  end

  test "an omniauth provider without credentials is not registered" do
    log_in(@user)
    get "/auth/google_oauth2" # GOOGLE_CLIENT_ID is not set in the test env
    assert_redirected_to "#{FRONTEND}?#{{ error: 'YouTube is not configured' }.to_query}"
  end

  test "a configured omniauth provider redirects to the platform" do
    OmniAuth.config.test_mode = false
    get "/auth/github"
    assert_response :redirect
    assert_match %r{\Ahttps://github\.com/login/oauth/authorize\?}, response.location
    assert_match "client_id=test-github-id", response.location
    # The callback goes through the frontend origin (Angular proxies /auth to Rails).
    assert_match({ redirect_uri: "http://localhost:4200/auth/github/callback" }.to_query, response.location)
  ensure
    OmniAuth.config.test_mode = true
  end

  test "omniauth failure redirects to the frontend" do
    get "/auth/failure", params: { message: "access_denied" }
    assert_redirected_to "#{FRONTEND}?#{{ error: 'Connection cancelled: access_denied' }.to_query}"
  end

  test "tiktok start redirects to tiktok with a state" do
    log_in(@user)
    with_env("TIKTOK_CLIENT_KEY" => "key", "TIKTOK_CLIENT_SECRET" => "secret") do
      get "/auth/tiktok"
    end
    assert_response :redirect
    assert_match %r{\Ahttps://www\.tiktok\.com/v2/auth/authorize/\?}, response.location
    assert_match "client_key=key", response.location
    assert_match "state=", response.location
    assert_match({ redirect_uri: "http://localhost:4200/auth/tiktok/callback" }.to_query, response.location)
  end

  test "tiktok start without configuration redirects with an error" do
    log_in(@user)
    with_env("TIKTOK_CLIENT_KEY" => nil, "TIKTOK_CLIENT_SECRET" => nil) { get "/auth/tiktok" }
    assert_match "not+configured", response.location
  end

  test "tiktok callback rejects an invalid state" do
    log_in(@user)
    get "/auth/tiktok/callback", params: { code: "c", state: "forged" }
    assert_match "invalid+state", response.location
    assert_equal 0, Account.count
  end

  test "tiktok callback exchanges the code and connects the account" do
    log_in(@user)
    with_env("TIKTOK_CLIENT_KEY" => "key", "TIKTOK_CLIENT_SECRET" => "secret") do
      get "/auth/tiktok"
      state = Rack::Utils.parse_query(URI(response.location).query)["state"]

      stub_http do |stubs|
        stubs.post("/v2/oauth/token/") do |env|
          assert_includes env.body, "code=the-code"
          json_response(access_token: "tt-token", refresh_token: "tt-refresh", expires_in: 86_400,
                        open_id: "open-1", scope: "user.info.basic")
        end
        stubs.get("/v2/user/info/") do
          json_response(data: { user: { display_name: "Tok", username: "tok", follower_count: 5 } }, error: { code: "ok" })
        end
        get "/auth/tiktok/callback", params: { code: "the-code", state: state }
      end
    end

    assert_redirected_to "#{FRONTEND}?connected=tiktok"
    account = @user.accounts.sole
    assert_equal "open-1", account.platform_user_id
    assert_equal "tok", account.username
    assert_equal "tt-refresh", account.refresh_token
  end

  INSTAGRAM_ENV = { "INSTAGRAM_CLIENT_ID" => "meta-app", "INSTAGRAM_CLIENT_SECRET" => "secret",
                    "INSTAGRAM_CONFIG_ID" => "config-1" }.freeze

  test "instagram start redirects to the facebook login dialog with the configuration" do
    log_in(@user)
    with_env(INSTAGRAM_ENV) { get "/auth/instagram" }
    assert_match %r{\Ahttps://www\.facebook\.com/v27\.0/dialog/oauth\?}, response.location
    query = Rack::Utils.parse_query(URI(response.location).query)
    assert_equal "meta-app", query["client_id"]
    assert_equal "config-1", query["config_id"]
    assert_equal "http://localhost:4200/auth/instagram/callback", query["redirect_uri"]
    assert_equal "true", query["override_default_response_type"]
  end

  test "instagram callback connects the instagram account assigned at login" do
    log_in(@user)
    with_env(INSTAGRAM_ENV) do
      get "/auth/instagram"
      state = Rack::Utils.parse_query(URI(response.location).query)["state"]

      stub_http do |stubs|
        stubs.get("/v27.0/oauth/access_token") do |env|
          assert_equal "c", env.params["code"]
          assert_equal "secret", env.params["client_secret"]
          json_response(access_token: "suat", token_type: "bearer")
        end
        stubs.get("/v27.0/me/assigned_instagram_accounts") do |env|
          assert_equal "suat", env.params["access_token"]
          json_response(data: [ { id: "1784", username: "insta" } ])
        end
        stubs.get("/v27.0/1784") { json_response(username: "insta", followers_count: 300, media_count: 9) }
        get "/auth/instagram/callback", params: { code: "c", state: state }
      end
    end

    assert_redirected_to "#{FRONTEND}?connected=instagram"
    account = @user.accounts.sole
    assert_equal "1784", account.platform_user_id
    assert_equal "suat", account.access_token
    assert_equal "insta", account.username
    assert_nil account.token_expires_at
    assert_equal 300, account.stats.sole.followers
  end

  test "instagram callback without a shared instagram account redirects with an error" do
    log_in(@user)
    with_env(INSTAGRAM_ENV) do
      get "/auth/instagram"
      state = Rack::Utils.parse_query(URI(response.location).query)["state"]

      stub_http do |stubs|
        stubs.get("/v27.0/oauth/access_token") { json_response(access_token: "suat") }
        stubs.get("/v27.0/me/assigned_instagram_accounts") { json_response(data: []) }
        get "/auth/instagram/callback", params: { code: "c", state: state }
      end
    end

    assert_match "no+Instagram+account+was+shared", response.location
    assert_equal 0, Account.count
  end
end
