require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "normalizes the email" do
    user = create_user(email: "  Someone@Example.COM ")
    assert_equal "someone@example.com", user.email
  end

  test "requires a password with at least 8 characters" do
    user = User.new(email: "a@example.com", password: "short")
    assert_not user.valid?
    assert user.errors[:password].any?
  end

  test "email must be unique" do
    create_user
    assert_not User.new(email: "user@example.com", password: "long-enough").valid?
  end
end
