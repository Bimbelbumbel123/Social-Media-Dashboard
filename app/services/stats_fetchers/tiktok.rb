module StatsFetchers
  class Tiktok < Base
    FIELDS = "open_id,display_name,avatar_url,username,profile_deep_link,follower_count,likes_count,video_count".freeze

    private

    def fetch
      conn = Http.connection("https://open.tiktokapis.com/v2/",
                             headers: { "Authorization" => "Bearer #{account.access_token}" })
      body = conn.get("user/info/", fields: FIELDS).body
      error = body["error"]
      if error.is_a?(Hash) && error["code"].present? && error["code"] != "ok"
        raise Http::Error, "TikTok: #{error['message'].presence || error['code']}"
      end

      user = body.dig("data", "user") || {}
      {
        metrics: {
          followers: int(user["follower_count"]),
          likes: int(user["likes_count"]),
          posts: int(user["video_count"])
        },
        profile: {
          username: user["username"].presence || user["display_name"],
          display_name: user["display_name"],
          avatar_url: user["avatar_url"],
          profile_url: user["profile_deep_link"]
        }
      }
    end
  end
end
