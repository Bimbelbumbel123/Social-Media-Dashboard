# Brings the schema in line with the OAuth based account model:
# accounts belong to a user and a platform, tokens are stored as text,
# users get a password and stats are stored once per account and day.
class ReworkAccountsForOauth < ActiveRecord::Migration[8.0]
  def change
    # --- users ---
    add_column :users, :password_digest, :string
    add_index :users, :email, unique: true

    # --- platforms ---
    add_column :platforms, :key, :string
    add_column :platforms, :color, :string
    add_index :platforms, :key, unique: true

    # --- accounts ---
    # The old string column "platform" clashes with the platform association.
    remove_column :accounts, :platform, :string
    remove_column :accounts, :account_id, :integer
    add_reference :accounts, :user, foreign_key: true
    add_reference :accounts, :platform, foreign_key: true
    change_column :accounts, :access_token, :text
    change_column :accounts, :refresh_token, :text
    add_column :accounts, :display_name, :string
    add_column :accounts, :avatar_url, :string
    add_column :accounts, :profile_url, :string
    add_column :accounts, :scopes, :string
    add_column :accounts, :last_synced_at, :datetime
    add_column :accounts, :last_sync_error, :string
    add_index :accounts, [ :user_id, :platform_id, :platform_user_id ], unique: true,
              name: "index_accounts_on_user_platform_uid"

    # --- stats ---
    change_column :stats, :followers, :bigint
    change_column :stats, :likes, :bigint
    add_column :stats, :views, :bigint
    add_index :stats, [ :account_id, :date ], unique: true
  end
end
