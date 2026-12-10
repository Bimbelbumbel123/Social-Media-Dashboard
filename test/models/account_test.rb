require "test_helper"

class AccountTest < ActiveSupport::TestCase
  setup { @user = create_user }

  test "record_snapshot! keeps one stat per day" do
    account = create_account(@user, "youtube")
    account.record_snapshot!(followers: 10)
    account.record_snapshot!(followers: 12, views: 99)

    assert_equal 1, account.stats.count
    assert_equal 12, account.stats.first.followers
    assert_equal 99, account.stats.first.views
  end

  test "growth compares the oldest snapshot in the window with the latest" do
    account = create_account(@user, "twitch")
    account.record_snapshot!(followers: 100, date: 40.days.ago.to_date)
    account.record_snapshot!(followers: 200, date: 30.days.ago.to_date)
    account.record_snapshot!(followers: 250, date: Date.current)

    assert_equal 25.0, account.reload.growth(days: 30)
  end

  test "growth is nil with a single snapshot" do
    account = create_account(@user, "github")
    account.record_snapshot!(followers: 5)
    assert_nil account.reload.growth
  end

  test "connect! updates an existing connection and keeps the old refresh token" do
    first = Account.connect!(user: @user, platform_key: "youtube", uid: "abc", username: "me",
                             access_token: "a1", refresh_token: "r1")
    second = Account.connect!(user: @user, platform_key: "youtube", uid: "abc", username: "me2",
                              access_token: "a2", refresh_token: nil)

    assert_equal first.id, second.id
    assert_equal "a2", second.access_token
    assert_equal "r1", second.refresh_token
    assert_equal "me2", second.username
  end

  test "the same platform account can be connected by two users" do
    other = create_user(email: "other@example.com")
    Account.connect!(user: @user, platform_key: "github", uid: "1", username: "x", access_token: "t")
    Account.connect!(user: other, platform_key: "github", uid: "1", username: "x", access_token: "t")
    assert_equal 2, Account.count
  end
end
