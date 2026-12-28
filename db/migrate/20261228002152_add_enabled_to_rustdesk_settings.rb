class AddEnabledToRustdeskSettings < ActiveRecord::Migration[8.0]
  def change
    add_column :rustdesk_settings, :enabled, :boolean, null: false, default: false
  end
end
