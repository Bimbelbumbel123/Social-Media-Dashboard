namespace :stats do
  desc "Fetch the current numbers of every connected account (run e.g. once a day)"
  task sync: :environment do
    Account.includes(:platform).find_each do |account|
      ok = AccountSync.new(account).call
      puts "#{account.platform.name} #{account.username}: #{ok ? 'ok' : account.last_sync_error}"
    end
  end
end
