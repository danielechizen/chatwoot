class CreateLeafWhatsappCallingTables < ActiveRecord::Migration[8.0]
  def change
    create_settings
    create_inbox_flags
    create_calls
  end

  private

  def create_settings
    create_table :leaf_whatsapp_calling_settings do |t|
      t.bigint :account_id, null: false
      t.boolean :enabled, default: false, null: false
      t.string :livekit_url, null: false, default: ''
      t.string :livekit_api_key, null: false, default: ''
      t.text :livekit_api_secret
      t.string :connector_url, null: false, default: ''
      t.text :connector_token
      t.string :recording_directory, null: false, default: ''
      t.timestamps
    end
    add_index :leaf_whatsapp_calling_settings, :account_id, unique: true
  end

  def create_inbox_flags
    create_table :leaf_whatsapp_calling_inboxes do |t|
      t.bigint :account_id, null: false
      t.bigint :inbox_id, null: false
      t.boolean :enabled, default: false, null: false
      t.boolean :recording_enabled, default: true, null: false
      t.timestamps
    end
    add_index :leaf_whatsapp_calling_inboxes, :account_id
    add_index :leaf_whatsapp_calling_inboxes, :inbox_id, unique: true
  end

  def create_calls
    create_table :leaf_whatsapp_calls do |t|
      t.bigint :account_id, null: false
      t.bigint :inbox_id, null: false
      t.bigint :conversation_id, null: false
      t.bigint :contact_id, null: false
      t.bigint :agent_id
      t.bigint :transfer_to_agent_id
      t.string :provider_call_id, null: false
      t.string :direction, null: false
      t.string :status, null: false
      t.string :room_name, null: false
      t.string :egress_id
      t.string :recording_path
      t.datetime :started_at
      t.datetime :ended_at
      t.timestamps
    end
    add_call_indexes
  end

  def add_call_indexes
    add_index :leaf_whatsapp_calls, :account_id
    add_index :leaf_whatsapp_calls, :conversation_id
    add_index :leaf_whatsapp_calls, :provider_call_id, unique: true
    add_index :leaf_whatsapp_calls, [:inbox_id, :status]
  end
end
