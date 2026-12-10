# Instagram API with Instagram Login (works for professional accounts:
# business and creator). Docs: developers.facebook.com/docs/instagram-platform
class InstagramAuthController < ApplicationController
  include OauthRedirects

  before_action :require_login_for_oauth!

  def start
    return redirect_to_frontend(error: "Instagram is not configured") unless Platform.configured?("instagram")

    query = {
      client_id: ENV["INSTAGRAM_CLIENT_ID"],
      redirect_uri: callback_url,
      response_type: "code",
      scope: "instagram_business_basic",
      state: new_oauth_state(:instagram)
    }
    redirect_to "https://www.instagram.com/oauth/authorize?#{query.to_query}", allow_other_host: true
  end

  def callback
    return redirect_to_frontend(error: "Instagram: invalid state, please try again") unless valid_oauth_state?(:instagram)
    return redirect_to_frontend(error: "Instagram: #{params[:error_description] || 'access denied'}") if params[:code].blank?

    short = Http.with_errors("Instagram") { exchange_code }
    long = Http.with_errors("Instagram") { exchange_for_long_lived(short[:token]) }

    account = Account.connect!(
      user: current_user,
      platform_key: "instagram",
      uid: short[:user_id],
      username: "Instagram account",
      access_token: long["access_token"].presence || short[:token],
      expires_at: Time.current + (long["expires_in"] || 3600).to_i.seconds,
      scopes: short[:permissions]
    )
    finish_connection(account)
  rescue Http::Error => e
    redirect_to_frontend(error: e.message)
  end

  private

  def callback_url
    ENV["INSTAGRAM_REDIRECT_URI"].presence || "#{request.base_url}/auth/instagram/callback"
  end

  def exchange_code
    body = Http.connection("https://api.instagram.com").post("oauth/access_token", {
      client_id: ENV["INSTAGRAM_CLIENT_ID"],
      client_secret: ENV["INSTAGRAM_CLIENT_SECRET"],
      grant_type: "authorization_code",
      redirect_uri: callback_url,
      code: params[:code]
    }).body
    # The response is either flat or wrapped in "data": [ ... ]
    data = body["data"].is_a?(Array) ? body["data"].first : body
    raise Http::Error, "Instagram: no access token received" if data["access_token"].blank?

    { token: data["access_token"], user_id: data["user_id"].to_s, permissions: Array(data["permissions"]).join(",") }
  end

  def exchange_for_long_lived(token)
    Http.connection("https://graph.instagram.com").get("access_token", {
      grant_type: "ig_exchange_token",
      client_secret: ENV["INSTAGRAM_CLIENT_SECRET"],
      access_token: token
    }).body
  end
end
