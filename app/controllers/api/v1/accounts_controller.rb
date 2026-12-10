module Api
  module V1
    class AccountsController < ApplicationController
      before_action :authenticate_user!
      before_action :set_account, only: %i[show destroy sync]

      def index
        accounts = current_user.accounts.includes(:platform, :stats).order(:created_at)
        render json: accounts.map(&:as_dashboard_json)
      end

      def show
        days = params.fetch(:days, 90).to_i.clamp(7, 365)
        render json: @account.as_dashboard_json(history_days: days)
      end

      # POST /api/v1/accounts/:id/sync
      def sync
        AccountSync.new(@account).call
        render json: @account.reload.as_dashboard_json
      end

      # POST /api/v1/accounts/sync
      def sync_all
        accounts = current_user.accounts.includes(:platform)
        results = accounts.map { |account| AccountSync.new(account).call }
        render json: { synced: results.count(true), failed: results.count(false) }
      end

      def destroy
        @account.destroy!
        head :no_content
      end

      private

      def set_account
        @account = current_user.accounts.includes(:platform, :stats).find(params[:id])
      end
    end
  end
end
