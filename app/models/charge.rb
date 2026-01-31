class Charge < ApplicationRecord
  has_many :disputes, dependent: :nullify

  validates :external_id, presence: true, uniqueness: true
  validates :amount_cents, presence: true
  validates :currency, presence: true
end

