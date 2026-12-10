require "test_helper"

class DashboardApiTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user
    log_in(@user)
  end

  test "dashboard lists platforms, accounts and totals" do
    yt = create_account(@user, "youtube")
    yt.record_snapshot!(followers: 100, date: 10.days.ago.to_date)
    yt.record_snapshot!(followers: 150, views: 1000)
    tw = create_account(@user, "twitch")
    tw.record_snapshot!(followers: 50, date: 10.days.ago.to_date)
    tw.record_snapshot!(followers: 40)
    create_account(create_user(email: "other@example.com"), "github") # not visible

    get "/api/v1/dashboard"
    assert_response :success
    body = response.parsed_body

    assert_equal %w[youtube instagram tiktok twitch github], body["platforms"].map { |p| p["key"] }
    assert_equal 1, body["platforms"].find { |p| p["key"] == "youtube" }["connected_accounts"]
    assert_equal 2, body["accounts"].size
    assert_equal 190, body["totals"]["followers"]
    assert_equal 1000, body["totals"]["views"]
    assert_equal 15.0, body["totals"]["average_growth"] # (+50% and -20%) / 2
    assert_equal 2, body["accounts"].first["history"].size
  end

  test "platform shows as configured when its env vars are set" do
    with_env("GITHUB_CLIENT_ID" => "id", "GITHUB_CLIENT_SECRET" => "secret") do
      get "/api/v1/dashboard"
    end
    github = response.parsed_body["platforms"].find { |p| p["key"] == "github" }
    assert github["configured"]
    assert_equal "/auth/github", github["connect_path"]
  end

  test "sync a single account" do
    account = create_account(@user, "github")
    stub_http do |stubs|
      stubs.get("/user") { json_response(login: "octo", followers: 9, public_repos: 1) }
      post "/api/v1/accounts/#{account.id}/sync"
    end
    assert_response :success
    assert_equal 9, response.parsed_body["followers"]
  end

  test "sync all accounts reports failures" do
    create_account(@user, "github")
    create_account(@user, "youtube", access_token: nil)
    stub_http do |stubs|
      stubs.get("/user") { json_response(login: "octo", followers: 9, public_repos: 1) }
      post "/api/v1/accounts/sync"
    end
    assert_response :success
    assert_equal({ "synced" => 1, "failed" => 1 }, response.parsed_body)
  end

  test "disconnect deletes the account and its stats" do
    account = create_account(@user, "github")
    account.record_snapshot!(followers: 1)
    delete "/api/v1/accounts/#{account.id}"
    assert_response :no_content
    assert_equal 0, Account.count
    assert_equal 0, Stat.count
  end

  test "accounts of other users cannot be touched" do
    foreign = create_account(create_user(email: "other@example.com"), "github")
    delete "/api/v1/accounts/#{foreign.id}"
    assert_response :not_found
    assert Account.exists?(foreign.id)
  end
end
