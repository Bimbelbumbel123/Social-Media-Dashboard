module Api
  module V1
    class SessionsController < ApplicationController
      before_action :authenticate_user!, only: :show

      def show
        render json: { user: current_user }
      end

      def create
        user = User.authenticate_by(email: params[:email].to_s.strip.downcase, password: params[:password].to_s)
        if user
          sign_in(user)
          render json: { user: user }, status: :created
        else
          render json: { error: "Invalid email or password" }, status: :unauthorized
        end
      end

      def destroy
        reset_session
        head :no_content
      end
    end
  end
end
