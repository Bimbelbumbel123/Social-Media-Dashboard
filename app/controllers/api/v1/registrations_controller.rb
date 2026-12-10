module Api
  module V1
    class RegistrationsController < ApplicationController
      def create
        user = User.new(params.expect(user: [ :name, :email, :password ]))
        if user.save
          sign_in(user)
          render json: { user: user }, status: :created
        else
          render json: { errors: user.errors.full_messages }, status: :unprocessable_entity
        end
      end
    end
  end
end
