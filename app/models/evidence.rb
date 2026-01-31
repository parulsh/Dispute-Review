class Evidence < ApplicationRecord
  self.table_name = "evidence"

  belongs_to :dispute

  validates :kind, presence: true
end

