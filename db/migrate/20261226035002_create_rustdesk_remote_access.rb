class CreateRustdeskRemoteAccess < ActiveRecord::Migration[8.0]
  def change
    create_table :rustdesk_settings do |t|
      t.references :account, null: false, index: { unique: true }
      t.string :hbbs_host, null: false
      t.string :public_key, null: false
      t.integer :session_expiry_minutes, null: false, default: 30
      t.timestamps
    end

    create_table :rustdesk_sessions do |t|
      t.references :account, null: false, index: true
      t.references :conversation, null: false, index: true
      t.references :user, null: false, index: true
      t.string :remote_id, null: false
      t.datetime :expires_at, null: false
      t.timestamps
    end

    add_index :rustdesk_sessions, [:conversation_id, :created_at]
  end
end
