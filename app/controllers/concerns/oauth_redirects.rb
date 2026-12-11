# Helpers shared by the OAuth controllers: they run in the browser, so they
# answer with redirects back to the Angular app instead of JSON.
module OauthRedirects
  extend ActiveSupport::Concern

  private

  def redirect_to_frontend(**query)
    url = "#{Rails.application.config.x.frontend_url}/dashboard"
    url += "?#{query.to_query}" if query.any?
    redirect_to url, allow_other_host: true
  end

  # The app runs on one origin (FRONTEND_URL): the Angular dev server proxies
  # /auth to Rails, so the platforms send the browser back there, where the
  # login cookie and the OAuth state live.
  def oauth_callback_url(provider)
    "#{Rails.application.config.x.frontend_url}/auth/#{provider}/callback"
  end

  def require_login_for_oauth!
    redirect_to_frontend(error: "Please log in before connecting an account") unless current_user
  end

  # Connects the account, then loads its first numbers right away.
  def finish_connection(account)
    synced = AccountSync.new(account).call
    query = { connected: account.platform_key }
    query[:error] = account.reload.last_sync_error unless synced
    redirect_to_frontend(**query)
  end

  def new_oauth_state(provider)
    session["oauth_state_#{provider}"] = SecureRandom.hex(24)
  end

  def valid_oauth_state?(provider)
    expected = session.delete("oauth_state_#{provider}")
    expected.present? && params[:state].present? &&
      ActiveSupport::SecurityUtils.secure_compare(expected, params[:state].to_s)
  end
end
