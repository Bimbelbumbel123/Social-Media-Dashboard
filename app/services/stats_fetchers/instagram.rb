module StatsFetchers
  # Instagram API with Instagram Login (professional accounts).
  class Instagram < Base
    FIELDS = "user_id,username,name,profile_picture_url,followers_count,media_count".freeze

    private

    def fetch
      me = Http.connection("https://graph.instagram.com/")
               .get("me", fields: FIELDS, access_token: account.access_token).body
      {
        metrics: { followers: int(me["followers_count"]), posts: int(me["media_count"]) },
        profile: {
          username: me["username"],
          display_name: me["name"],
          avatar_url: me["profile_picture_url"],
          profile_url: "https://www.instagram.com/#{me['username']}"
        }
      }
    end
  end
end
