# Callback for the OmniAuth providers (YouTube via Google, Twitch, GitHub).
class OmniauthCallbacksController < ApplicationController
  include OauthRedirects

  before_action :require_login_for_oauth!, only: :create

  def create
    auth = request.env["omniauth.auth"]
    platform_key = Platform::OMNIAUTH_PROVIDERS[auth&.provider.to_s]
    return redirect_to_frontend(error: "Unknown provider") unless platform_key

    credentials = auth.credentials
    account = Account.connect!(
      user: current_user,
      platform_key: platform_key,
      uid: auth.uid,
      username: auth.info.nickname.presence || auth.info.name.presence || auth.info.email,
      display_name: auth.info.name,
      avatar_url: auth.info.image,
      access_token: credentials.token,
      refresh_token: credentials.refresh_token,
      expires_at: credentials.expires && credentials.expires_at ? Time.zone.at(credentials.expires_at) : nil,
      scopes: credentials.scope
    )
    finish_connection(account)
  end

  def not_configured
    platform = Platform::CATALOG[Platform::OMNIAUTH_PROVIDERS[params[:provider]]]
    name = platform ? platform[:name] : params[:provider].to_s.titleize
    redirect_to_frontend(error: "#{name} is not configured")
  end

  def failure
    redirect_to_frontend(error: "Connection cancelled: #{params[:message].presence || 'unknown error'}")
  end
end
