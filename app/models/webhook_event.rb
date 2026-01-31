class WebhookEvent < ApplicationRecord
  validates :event_key, presence: true, uniqueness: true
  validates :dispute_external_id, presence: true
  validates :event_type, presence: true
  validates :occurred_at, presence: true
end

