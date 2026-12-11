require "test_helper"

class StatsFetchersTest < ActiveSupport::TestCase
  setup { @user = create_user }

  test "youtube reads subscribers, views and videos" do
    account = create_account(@user, "youtube")
    stub_http do |stubs|
      stubs.get("/youtube/v3/channels") do |env|
        assert_equal "Bearer token-youtube", env.request_headers["Authorization"]
        assert_equal "true", env.params["mine"]
        json_response(items: [ {
          id: "UC1", snippet: { title: "My Channel", customUrl: "@mychannel",
                                thumbnails: { default: { url: "https://img/y.png" } } },
          statistics: { subscriberCount: "1500", viewCount: "90000", videoCount: "42", hiddenSubscriberCount: false }
        } ])
      end
      result = StatsFetchers::Base.for(account).call
      assert_equal({ followers: 1500, views: 90000, posts: 42 }, result[:metrics])
      assert_equal "@mychannel", result[:profile][:username]
      assert_equal "https://www.youtube.com/channel/UC1", result[:profile][:profile_url]
    end
  end

  test "youtube without channel raises a readable error" do
    account = create_account(@user, "youtube")
    stub_http do |stubs|
      stubs.get("/youtube/v3/channels") { json_response(items: []) }
      error = assert_raises(Http::Error) { StatsFetchers::Base.for(account).call }
      assert_match "no YouTube channel", error.message
    end
  end

  test "twitch reads followers total and videos" do
    account = create_account(@user, "twitch")
    with_env("TWITCH_CLIENT_ID" => "cid") do
      stub_http do |stubs|
        stubs.get("/helix/users") do |env|
          assert_equal "cid", env.request_headers["Client-Id"]
          json_response(data: [ { id: "77", login: "streamer", display_name: "Streamer", profile_image_url: "https://img/t.png" } ])
        end
        stubs.get("/helix/channels/followers") do |env|
          assert_equal "77", env.params["broadcaster_id"]
          json_response(total: 321, data: [])
        end
        stubs.get("/helix/videos") { json_response(data: [ {}, {}, {} ]) }

        result = StatsFetchers::Base.for(account).call
        assert_equal({ followers: 321, posts: 3 }, result[:metrics])
        assert_equal "https://www.twitch.tv/streamer", result[:profile][:profile_url]
      end
    end
  end

  test "instagram reads followers and media count" do
    account = create_account(@user, "instagram", platform_user_id: "1784")
    stub_http do |stubs|
      stubs.get("/v27.0/1784") do |env|
        assert_equal "token-instagram", env.params["access_token"]
        json_response(id: "1784", username: "insta", name: "Insta", followers_count: 800, media_count: 55)
      end
      result = StatsFetchers::Base.for(account).call
      assert_equal({ followers: 800, posts: 55 }, result[:metrics])
      assert_equal "insta", result[:profile][:username]
    end
  end

  test "tiktok reads followers, likes and videos" do
    account = create_account(@user, "tiktok")
    stub_http do |stubs|
      stubs.get("/v2/user/info/") do
        json_response(data: { user: { open_id: "o1", display_name: "Tok", username: "tok",
                                      follower_count: 1000, likes_count: 50000, video_count: 12 } },
                      error: { code: "ok", message: "" })
      end
      result = StatsFetchers::Base.for(account).call
      assert_equal({ followers: 1000, likes: 50000, posts: 12 }, result[:metrics])
    end
  end

  test "tiktok api errors are reported" do
    account = create_account(@user, "tiktok")
    stub_http do |stubs|
      stubs.get("/v2/user/info/") do
        json_response(data: {}, error: { code: "scope_not_authorized", message: "missing scope" })
      end
      error = assert_raises(Http::Error) { StatsFetchers::Base.for(account).call }
      assert_equal "TikTok: missing scope", error.message
    end
  end

  test "github reads followers and repos" do
    account = create_account(@user, "github")
    stub_http do |stubs|
      stubs.get("/user") do
        json_response(login: "octo", name: "Octo", followers: 7, public_repos: 20,
                      avatar_url: "https://img/g.png", html_url: "https://github.com/octo")
      end
      result = StatsFetchers::Base.for(account).call
      assert_equal({ followers: 7, posts: 20 }, result[:metrics])
    end
  end

  test "http errors become Http::Error with the api message" do
    account = create_account(@user, "github")
    stub_http do |stubs|
      stubs.get("/user") { [ 401, { "Content-Type" => "application/json" }, { message: "Bad credentials" }.to_json ] }
      error = assert_raises(Http::Error) { StatsFetchers::Base.for(account).call }
      assert_equal "GitHub: Bad credentials", error.message
    end
  end
end
