# Refreshes the token if needed, fetches the current numbers of an account
# and stores them as today's snapshot. Errors are stored on the account so
# the dashboard can show them; #call returns true on success.
class AccountSync
  def initialize(account)
    @account = account
  end

  def call
    raise Http::Error, "#{@account.platform.name}: account has no access token, please reconnect" if @account.access_token.blank?

    TokenRefresher.new(@account).refresh_if_needed!
    result = StatsFetchers::Base.for(@account).call

    Account.transaction do
      @account.record_snapshot!(**result[:metrics])
      @account.update!(**result[:profile].compact_blank, last_synced_at: Time.current, last_sync_error: nil)
    end
    true
  rescue Http::Error => e
    @account.update_columns(last_sync_error: e.message.truncate(250), updated_at: Time.current)
    false
  end
end
