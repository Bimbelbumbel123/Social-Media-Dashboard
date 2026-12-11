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

  test "instagram callback exchanges the code for a long lived token" do
    log_in(@user)
    with_env("INSTAGRAM_CLIENT_ID" => "ig", "INSTAGRAM_CLIENT_SECRET" => "secret") do
      get "/auth/instagram"
      assert_match %r{\Ahttps://www\.instagram\.com/oauth/authorize\?}, response.location
      state = Rack::Utils.parse_query(URI(response.location).query)["state"]

      stub_http do |stubs|
        stubs.post("/oauth/access_token") do
          json_response(data: [ { access_token: "short", user_id: 99, permissions: [ "instagram_business_basic" ] } ])
        end
        stubs.get("/access_token") { json_response(access_token: "long", expires_in: 5_184_000) }
        stubs.get("/me") { json_response(username: "insta", followers_count: 300, media_count: 9) }
        get "/auth/instagram/callback", params: { code: "c", state: state }
      end
    end

    assert_redirected_to "#{FRONTEND}?connected=instagram"
    account = @user.accounts.sole
    assert_equal "99", account.platform_user_id
    assert_equal "long", account.access_token
    assert_equal "insta", account.username
    assert account.token_expires_at > 50.days.from_now
  end
end
