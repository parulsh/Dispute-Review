class User < ApplicationRecord
  has_secure_password

  ROLES = %w[admin reviewer read_only].freeze

  has_many :case_actions, foreign_key: :actor_id, inverse_of: :actor, dependent: :nullify

  validates :email, presence: true, uniqueness: true
  validates :role, presence: true, inclusion: { in: ROLES }
  validates :time_zone, presence: true

  def admin?
    role == "admin"
  end

  def reviewer?
    role == "reviewer"
  end

  def read_only?
    role == "read_only"
  end
end

