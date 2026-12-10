# Platforms are needed in every environment.
Platform::CATALOG.each_key { |key| Platform.for(key) }

# Development only: a demo login with sample data, so the dashboard can be
# tried without registering apps with the platforms.
#   E-mail: demo@example.com   Password: demo-password
if Rails.env.development?
  demo = User.find_or_initialize_by(email: "demo@example.com")
  demo.update!(name: "Demo User", username: "demo", password: "demo-password")

  samples = {
    "youtube" => { followers: 12_400, daily: 35, likes: nil, views: 840_000, posts: 86 },
    "instagram" => { followers: 25_600, daily: 60, likes: nil, views: nil, posts: 312 },
    "tiktok" => { followers: 48_900, daily: 140, likes: 1_250_000, views: nil, posts: 154 },
    "twitch" => { followers: 3_100, daily: -4, likes: nil, views: nil, posts: 42 }
  }

  samples.each do |key, sample|
    account = demo.accounts.find_or_initialize_by(platform: Platform.for(key), platform_user_id: "demo-#{key}")
    account.update!(username: "demo_#{key}", display_name: "Demo #{Platform::CATALOG[key][:name]}",
                    access_token: nil, last_synced_at: Time.current, last_sync_error: nil)

    60.downto(0) do |days_ago|
      wobble = ((days_ago * 7) % 11) - 5
      account.record_snapshot!(
        date: Date.current - days_ago,
        followers: sample[:followers] - (days_ago * sample[:daily]) + wobble,
        likes: sample[:likes] && sample[:likes] - days_ago * 900,
        views: sample[:views] && sample[:views] - days_ago * 2_500,
        posts: sample[:posts] - days_ago / 7
      )
    end
  end
end

puts "Platforms: #{Platform.count}, users: #{User.count}, accounts: #{Account.count}, stats: #{Stat.count}"
