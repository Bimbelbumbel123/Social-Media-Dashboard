class Stat < ApplicationRecord
  belongs_to :account

  validates :date, presence: true, uniqueness: { scope: :account_id }

  scope :chronological, -> { order(:date) }
end
