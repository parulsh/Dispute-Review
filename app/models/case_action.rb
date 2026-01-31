class CaseAction < ApplicationRecord
  belongs_to :dispute
  belongs_to :actor, class_name: "User", optional: true

  validates :action, presence: true
end

