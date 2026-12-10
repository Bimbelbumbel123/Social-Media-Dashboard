module Api
  module V1
    class DashboardController < ApplicationController
      before_action :authenticate_user!

      def index
        days = params.fetch(:days, 30).to_i.clamp(7, 365)
        accounts = current_user.accounts.includes(:platform, :stats).order(:created_at)
        account_json = accounts.map { |account| account.as_dashboard_json(history_days: days) }

        render json: {
          user: current_user,
          days: days,
          platforms: platforms_json(accounts),
          accounts: account_json,
          totals: totals(account_json)
        }
      end

      private

      def platforms_json(accounts)
        Platform::CATALOG.map do |key, info|
          {
            key: key,
            name: info[:name],
            color: info[:color],
            connect_path: info[:connect_path],
            configured: Platform.configured?(key),
            connected_accounts: accounts.count { |a| a.platform.key == key }
          }
        end
      end

      def totals(accounts)
        growths = accounts.filter_map { |a| a[:growth] }
        {
          accounts: accounts.size,
          followers: accounts.sum { |a| a[:followers].to_i },
          likes: accounts.sum { |a| a[:likes].to_i },
          views: accounts.sum { |a| a[:views].to_i },
          posts: accounts.sum { |a| a[:posts].to_i },
          average_growth: growths.any? ? (growths.sum / growths.size).round(1) : nil
        }
      end
    end
  end
end
