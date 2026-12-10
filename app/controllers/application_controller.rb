class ApplicationController < ActionController::API
  include ActionController::Cookies

  rescue_from ActiveRecord::RecordNotFound do
    render json: { error: "Not found" }, status: :not_found
  end

  private

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = session[:user_id] && User.find_by(id: session[:user_id])
  end

  def authenticate_user!
    render json: { error: "Not logged in" }, status: :unauthorized unless current_user
  end

  def sign_in(user)
    reset_session # prevents session fixation
    session[:user_id] = user.id
  end
end
