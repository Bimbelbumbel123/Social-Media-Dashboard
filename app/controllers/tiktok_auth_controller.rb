# TikTok Login Kit for Web. Docs: developers.tiktok.com/doc/login-kit-web
class TiktokAuthController < ApplicationController
  include OauthRedirects

  SCOPES = "user.info.basic,user.info.profile,user.info.stats".freeze

  before_action :require_login_for_oauth!

  def start
    return redirect_to_frontend(error: "TikTok is not configured") unless Platform.configured?("tiktok")

    query = {
      client_key: ENV["TIKTOK_CLIENT_KEY"],
      scope: SCOPES,
      response_type: "code",
      redirect_uri: callback_url,
      state: new_oauth_state(:tiktok)
    }
    redirect_to "https://www.tiktok.com/v2/auth/authorize/?#{query.to_query}", allow_other_host: true
  end

  def callback
    return redirect_to_frontend(error: "TikTok: invalid state, please try again") unless valid_oauth_state?(:tiktok)
    return redirect_to_frontend(error: "TikTok: #{params[:error_description] || 'access denied'}") if params[:code].blank?

    data = Http.with_errors("TikTok") { exchange_code }
    account = Account.connect!(
      user: current_user,
      platform_key: "tiktok",
      uid: data["open_id"],
      username: "TikTok account",
      access_token: data["access_token"],
      refresh_token: data["refresh_token"],
      expires_at: Time.current + data["expires_in"].to_i.seconds,
      scopes: data["scope"]
    )
    finish_connection(account)
  rescue Http::Error => e
    redirect_to_frontend(error: e.message)
  end

  private

  def callback_url
    ENV["TIKTOK_REDIRECT_URI"].presence || "#{request.base_url}/auth/tiktok/callback"
  end

  def exchange_code
    body = Http.connection("https://open.tiktokapis.com").post("v2/oauth/token/", {
      client_key: ENV["TIKTOK_CLIENT_KEY"],
      client_secret: ENV["TIKTOK_CLIENT_SECRET"],
      code: params[:code],
      grant_type: "authorization_code",
      redirect_uri: callback_url
    }).body
    raise Http::Error, "TikTok: #{body['error_description'].presence || body['error'] || 'no access token received'}" if body["access_token"].blank?

    body
  end
end
