# Instagram API with Unified Login (Facebook Login for Business with a
# configuration that grants Instagram assets; works for professional accounts:
# business and creator).
# Docs: developers.facebook.com/documentation/instagram-platform/instagram-api-with-unified-login
#
# INSTAGRAM_CLIENT_ID / INSTAGRAM_CLIENT_SECRET are the Meta app ID and app secret
# (not the Instagram app ID), INSTAGRAM_CONFIG_ID is the login configuration.
class InstagramAuthController < ApplicationController
  include OauthRedirects

  GRAPH_URL = "https://graph.facebook.com/v27.0/".freeze

  before_action :require_login_for_oauth!

  def start
    return redirect_to_frontend(error: "Instagram is not configured") unless Platform.configured?("instagram")

    query = {
      client_id: ENV["INSTAGRAM_CLIENT_ID"],
      config_id: ENV["INSTAGRAM_CONFIG_ID"],
      redirect_uri: callback_url,
      response_type: "code",
      # Required for configurations that issue business integration system user tokens.
      override_default_response_type: true,
      state: new_oauth_state(:instagram)
    }
    redirect_to "https://www.facebook.com/v27.0/dialog/oauth?#{query.to_query}", allow_other_host: true
  end

  def callback
    return redirect_to_frontend(error: "Instagram: invalid state, please try again") unless valid_oauth_state?(:instagram)
    return redirect_to_frontend(error: "Instagram: #{params[:error_description] || 'access denied'}") if params[:code].blank?

    token = Http.with_errors("Instagram") { exchange_code }
    instagram = Http.with_errors("Instagram") { assigned_instagram_account(token["access_token"]) }

    account = Account.connect!(
      user: current_user,
      platform_key: "instagram",
      uid: instagram["id"],
      username: instagram["username"],
      access_token: token["access_token"],
      # These tokens do not expire unless the configuration says so.
      expires_at: token["expires_in"].present? ? Time.current + token["expires_in"].to_i.seconds : nil
    )
    finish_connection(account)
  rescue Http::Error => e
    redirect_to_frontend(error: e.message)
  end

  private

  def callback_url
    ENV["INSTAGRAM_REDIRECT_URI"].presence || oauth_callback_url("instagram")
  end

  def exchange_code
    body = Http.connection(GRAPH_URL).get("oauth/access_token", {
      client_id: ENV["INSTAGRAM_CLIENT_ID"],
      client_secret: ENV["INSTAGRAM_CLIENT_SECRET"],
      redirect_uri: callback_url,
      code: params[:code]
    }).body
    raise Http::Error, "Instagram: no access token received" if body["access_token"].blank?

    body
  end

  # The token belongs to a business integration system user, so /me is not the
  # Instagram account: the account comes from the assets granted at login.
  def assigned_instagram_account(token)
    accounts = Http.connection(GRAPH_URL)
                   .get("me/assigned_instagram_accounts", fields: "id,username", access_token: token)
                   .body["data"]
    raise Http::Error, "Instagram: no Instagram account was shared during login" if accounts.blank?

    accounts.first
  end
end
