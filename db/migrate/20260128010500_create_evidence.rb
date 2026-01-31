class CreateEvidence < ActiveRecord::Migration[8.1]
  def change
    create_table :evidence do |t|
      t.references :dispute, null: false, foreign_key: true
      t.string :kind, null: false
      t.jsonb :metadata, null: false, default: {}

      t.datetime :created_at, null: false
    end
  end
end

