class Account < ApplicationRecord
  belongs_to :user
  belongs_to :platform
  has_many :stats, dependent: :destroy

  validates :username, presence: true
  # platform_user_id is the uid the platform uses for this account
  validates :platform_user_id, presence: true, uniqueness: { scope: [ :user_id, :platform_id ] }

  delegate :key, to: :platform, prefix: true

  # Creates or updates the connection of a platform account for a user.
  def self.connect!(user:, platform_key:, uid:, username:, access_token:, refresh_token: nil,
                    expires_at: nil, **profile)
    platform = Platform.for(platform_key)
    account = user.accounts.find_or_initialize_by(platform: platform, platform_user_id: uid.to_s)
    account.assign_attributes(
      username: username.presence || account.username || "#{platform.name} account",
      access_token: access_token,
      # Some providers only send a refresh token on the first consent.
      refresh_token: refresh_token.presence || account.refresh_token,
      token_expires_at: expires_at,
      last_sync_error: nil,
      **profile.compact
    )
    account.save!
    account
  end

  def token_expires_soon?(within: 5.minutes)
    token_expires_at.present? && token_expires_at < within.from_now
  end

  # Stores one snapshot per day; a second sync on the same day overwrites it.
  def record_snapshot!(followers:, likes: nil, views: nil, posts: nil, date: Date.current)
    stat = stats.find_or_initialize_by(date: date)
    stat.update!(followers: followers, likes: likes, views: views, posts: posts)
    stat
  end

  def latest_stat
    stats.max_by(&:date)
  end

  # Follower growth in percent between the oldest snapshot inside the window and the latest one.
  def growth(days: 30)
    latest = latest_stat
    return nil unless latest&.followers

    since = latest.date - days
    base = stats.select { |s| s.date >= since && s.followers }.min_by(&:date)
    return nil if base.nil? || base == latest || base.followers.to_i.zero?

    ((latest.followers - base.followers) * 100.0 / base.followers).round(1)
  end

  def as_dashboard_json(history_days: 30)
    latest = latest_stat
    since = Date.current - history_days
    {
      id: id,
      platform: platform.key,
      platform_name: platform.name,
      color: platform.color,
      username: username,
      display_name: display_name,
      avatar_url: avatar_url,
      profile_url: profile_url,
      followers: latest&.followers,
      likes: latest&.likes,
      views: latest&.views,
      posts: latest&.posts,
      growth: growth(days: history_days),
      last_synced_at: last_synced_at,
      last_sync_error: last_sync_error,
      history: stats.select { |s| s.date >= since }.sort_by(&:date).map do |s|
        { date: s.date, followers: s.followers, likes: s.likes, views: s.views, posts: s.posts }
      end
    }
  end
end
