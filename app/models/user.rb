class User < ApplicationRecord
  has_secure_password

  has_many :accounts, dependent: :destroy
  has_many :platforms, through: :accounts

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true

  def as_json(*)
    { id: id, name: name, email: email }
  end
end
