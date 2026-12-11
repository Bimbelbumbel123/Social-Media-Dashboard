module StatsFetchers
  # Instagram API with Unified Login (professional accounts): the account's
  # Instagram user ID is read on graph.facebook.com.
  class Instagram < Base
    FIELDS = "username,name,profile_picture_url,followers_count,media_count".freeze

    private

    def fetch
      me = Http.connection(InstagramAuthController::GRAPH_URL)
               .get(account.platform_user_id.to_s, fields: FIELDS, access_token: account.access_token).body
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
