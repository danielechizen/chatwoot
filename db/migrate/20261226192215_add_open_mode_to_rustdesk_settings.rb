class AddOpenModeToRustdeskSettings < ActiveRecord::Migration[8.0]
  def change
    add_column :rustdesk_settings, :open_mode, :string, null: false, default: 'local'
  end
end
