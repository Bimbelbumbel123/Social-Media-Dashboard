module StatsFetchers
  class Twitch < Base
    private

    def fetch
      conn = Http.connection("https://api.twitch.tv/helix/", headers: {
        "Authorization" => "Bearer #{account.access_token}",
        "Client-Id" => ENV["TWITCH_CLIENT_ID"].to_s
      })
      user = conn.get("users").body["data"]&.first
      raise Http::Error, "Twitch: user not found" unless user

      # Without moderator rights only the total is returned, which is all we need.
      followers = conn.get("channels/followers", broadcaster_id: user["id"], first: 1).body["total"]
      videos = conn.get("videos", user_id: user["id"], first: 100).body["data"]

      {
        metrics: { followers: int(followers), posts: videos&.size },
        profile: {
          username: user["login"],
          display_name: user["display_name"],
          avatar_url: user["profile_image_url"],
          profile_url: "https://www.twitch.tv/#{user['login']}"
        }
      }
    end
  end
end
