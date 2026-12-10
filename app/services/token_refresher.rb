# Refreshes an account's access token when it is about to expire.
class TokenRefresher
  def initialize(account)
    @account = account
  end

  def refresh_if_needed!
    return unless needs_refresh?

    Http.with_errors(@account.platform.name) { refresh! }
  end

  private

  def needs_refresh?
    case @account.platform_key
    # Instagram long-lived tokens last 60 days and are refreshed with themselves.
    when "instagram" then @account.token_expires_soon?(within: 7.days)
    when "youtube", "twitch", "tiktok"
      @account.refresh_token.present? && @account.token_expires_soon?
    else false
    end
  end

  def refresh!
    case @account.platform_key
    when "youtube" then refresh_google
    when "twitch" then refresh_twitch
    when "tiktok" then refresh_tiktok
    when "instagram" then refresh_instagram
    end
  end

  def refresh_google
    data = Http.connection("https://oauth2.googleapis.com").post("token", {
      client_id: ENV["GOOGLE_CLIENT_ID"],
      client_secret: ENV["GOOGLE_CLIENT_SECRET"],
      refresh_token: @account.refresh_token,
      grant_type: "refresh_token"
    }).body
    store(data)
  end

  def refresh_twitch
    data = Http.connection("https://id.twitch.tv").post("oauth2/token", {
      client_id: ENV["TWITCH_CLIENT_ID"],
      client_secret: ENV["TWITCH_CLIENT_SECRET"],
      refresh_token: @account.refresh_token,
      grant_type: "refresh_token"
    }).body
    store(data)
  end

  def refresh_tiktok
    data = Http.connection("https://open.tiktokapis.com").post("v2/oauth/token/", {
      client_key: ENV["TIKTOK_CLIENT_KEY"],
      client_secret: ENV["TIKTOK_CLIENT_SECRET"],
      refresh_token: @account.refresh_token,
      grant_type: "refresh_token"
    }).body
    store(data)
  end

  def refresh_instagram
    data = Http.connection("https://graph.instagram.com").get("refresh_access_token", {
      grant_type: "ig_refresh_token",
      access_token: @account.access_token
    }).body
    store(data)
  end

  def store(data)
    raise Http::Error, "#{@account.platform.name}: token refresh returned no access token" if data["access_token"].blank?

    @account.update!(
      access_token: data["access_token"],
      refresh_token: data["refresh_token"].presence || @account.refresh_token,
      token_expires_at: data["expires_in"] ? Time.current + data["expires_in"].to_i.seconds : nil
    )
  end
end
