class CreateCaseActions < ActiveRecord::Migration[8.1]
  def change
    create_table :case_actions do |t|
      t.references :dispute, null: false, foreign_key: true
      t.bigint :actor_id, null: true
      t.string :action, null: false
      t.text :note
      t.jsonb :details, null: false, default: {}

      t.datetime :created_at, null: false
    end

    add_index :case_actions, :actor_id
  end
end

