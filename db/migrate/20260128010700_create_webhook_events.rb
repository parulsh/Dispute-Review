class CreateWebhookEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :webhook_events do |t|
      t.string :event_key, null: false
      t.string :dispute_external_id, null: false
      t.string :event_type, null: false
      t.datetime :occurred_at, null: false
      t.jsonb :raw_payload, null: false, default: {}
      t.datetime :processed_at

      t.timestamps
    end

    add_index :webhook_events, :event_key, unique: true
    add_index :webhook_events, :dispute_external_id
    add_index :webhook_events, :event_type
  end
end

