class FetchStatsJob < ApplicationJob
  queue_as :default

  # Without an id every account is synced (e.g. from a daily schedule).
  def perform(account_id = nil)
    scope = account_id ? Account.where(id: account_id) : Account.all
    scope.includes(:platform).find_each { |account| AccountSync.new(account).call }
  end
end
