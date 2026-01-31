class AddIndexesToDisputesAndCaseActions < ActiveRecord::Migration[8.1]
  def change
    add_index :disputes, :opened_at
    add_index :disputes, :closed_at
    add_index :case_actions, :created_at
  end
end
