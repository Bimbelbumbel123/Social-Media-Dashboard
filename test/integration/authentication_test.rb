require "test_helper"

class AuthenticationTest < ActionDispatch::IntegrationTest
  test "register, read session and log out" do
    post "/api/v1/registrations", params: { user: { name: "Ann", email: "ann@example.com", password: "long-password" } }, as: :json
    assert_response :created
    assert_equal "ann@example.com", response.parsed_body.dig("user", "email")

    get "/api/v1/session"
    assert_response :success
    assert_equal "Ann", response.parsed_body.dig("user", "name")

    delete "/api/v1/session"
    assert_response :no_content

    get "/api/v1/session"
    assert_response :unauthorized
  end

  test "registration errors are returned" do
    post "/api/v1/registrations", params: { user: { email: "bad", password: "x" } }, as: :json
    assert_response :unprocessable_entity
    assert response.parsed_body["errors"].any?
  end

  test "login with wrong password fails" do
    user = create_user
    post "/api/v1/session", params: { email: user.email, password: "wrong" }, as: :json
    assert_response :unauthorized
  end

  test "login is case insensitive for the email" do
    create_user(email: "case@example.com")
    post "/api/v1/session", params: { email: "CASE@example.com", password: "secret-password" }, as: :json
    assert_response :created
  end

  test "dashboard needs a login" do
    get "/api/v1/dashboard"
    assert_response :unauthorized
  end
end
