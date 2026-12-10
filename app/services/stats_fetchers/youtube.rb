module StatsFetchers
  class Youtube < Base
    private

    def fetch
      conn = Http.connection("https://www.googleapis.com/youtube/v3/",
                             headers: { "Authorization" => "Bearer #{account.access_token}" })
      item = conn.get("channels", part: "snippet,statistics", mine: true).body["items"]&.first
      raise Http::Error, "YouTube: this Google account has no YouTube channel" unless item

      stats = item["statistics"] || {}
      snippet = item["snippet"] || {}
      {
        metrics: {
          followers: stats["hiddenSubscriberCount"] ? nil : int(stats["subscriberCount"]),
          views: int(stats["viewCount"]),
          posts: int(stats["videoCount"])
        },
        profile: {
          username: snippet["customUrl"].presence || snippet["title"],
          display_name: snippet["title"],
          avatar_url: snippet.dig("thumbnails", "default", "url"),
          profile_url: "https://www.youtube.com/channel/#{item['id']}"
        }
      }
    end
  end
end
