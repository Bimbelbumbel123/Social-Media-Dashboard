module StatsFetchers
  # A fetcher reads the current numbers of one connected account.
  # #call returns { metrics: { followers:, likes:, views:, posts: }, profile: { ... } }
  class Base
    def self.for(account)
      {
        "youtube" => Youtube,
        "twitch" => Twitch,
        "instagram" => Instagram,
        "tiktok" => Tiktok,
        "github" => Github
      }.fetch(account.platform_key).new(account)
    end

    def initialize(account)
      @account = account
    end

    def call
      Http.with_errors(@account.platform.name) { fetch }
    end

    private

    attr_reader :account

    def fetch
      raise NotImplementedError
    end

    def int(value)
      value.nil? ? nil : value.to_i
    end
  end
end
