require "test_helper"

class AccountSyncTest < ActiveSupport::TestCase
  setup { @user = create_user }

  test "stores a snapshot and updates the profile" do
    account = create_account(@user, "github")
    stub_http do |stubs|
      stubs.get("/user") { json_response(login: "octo", name: "Octo", followers: 7, public_repos: 3, html_url: "https://github.com/octo") }
      assert AccountSync.new(account).call
    end

    account.reload
    assert_equal "octo", account.username
    assert_equal 7, account.stats.first.followers
    assert_not_nil account.last_synced_at
    assert_nil account.last_sync_error
  end

  test "stores the error when the api fails" do
    account = create_account(@user, "github")
    stub_http do |stubs|
      stubs.get("/user") { [ 500, {}, "boom" ] }
      assert_not AccountSync.new(account).call
    end
    assert_match "GitHub:", account.reload.last_sync_error
    assert_equal 0, account.stats.count
  end

  test "accounts without token are not synced" do
    account = create_account(@user, "youtube", access_token: nil)
    assert_not AccountSync.new(account).call
    assert_match "reconnect", account.reload.last_sync_error
  end

  test "refreshes an expired google token before fetching" do
    account = create_account(@user, "youtube", refresh_token: "refresh-1", token_expires_at: 1.minute.ago)
    with_env("GOOGLE_CLIENT_ID" => "gid", "GOOGLE_CLIENT_SECRET" => "gsecret") do
      stub_http do |stubs|
        stubs.post("/token") do |env|
          assert_includes env.body, "refresh_token=refresh-1"
          json_response(access_token: "new-token", expires_in: 3600)
        end
        stubs.get("/youtube/v3/channels") do |env|
          assert_equal "Bearer new-token", env.request_headers["Authorization"]
          json_response(items: [ { id: "UC1", snippet: { title: "Chan" }, statistics: { subscriberCount: "5" } } ])
        end
        assert AccountSync.new(account).call
      end
    end
    account.reload
    assert_equal "new-token", account.access_token
    assert_equal "refresh-1", account.refresh_token
    assert account.token_expires_at > 50.minutes.from_now
  end

  test "refreshes an instagram token that expires within a week" do
    account = create_account(@user, "instagram", token_expires_at: 3.days.from_now)
    stub_http do |stubs|
      stubs.get("/refresh_access_token") { json_response(access_token: "ig-new", expires_in: 5_184_000) }
      stubs.get("/me") { json_response(username: "insta", followers_count: 1, media_count: 1) }
      assert AccountSync.new(account).call
    end
    assert_equal "ig-new", account.reload.access_token
  end
end
