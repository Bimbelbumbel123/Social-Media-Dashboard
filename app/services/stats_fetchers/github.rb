module StatsFetchers
  class Github < Base
    private

    def fetch
      conn = Http.connection("https://api.github.com/", headers: {
        "Authorization" => "Bearer #{account.access_token}",
        "Accept" => "application/vnd.github+json"
      })
      user = conn.get("user").body
      {
        metrics: { followers: int(user["followers"]), posts: int(user["public_repos"]) },
        profile: {
          username: user["login"],
          display_name: user["name"],
          avatar_url: user["avatar_url"],
          profile_url: user["html_url"]
        }
      }
    end
  end
end
