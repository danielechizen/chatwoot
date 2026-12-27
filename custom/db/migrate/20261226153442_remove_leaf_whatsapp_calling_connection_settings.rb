class RemoveLeafWhatsappCallingConnectionSettings < ActiveRecord::Migration[8.0]
  def change
    remove_column :leaf_whatsapp_calling_settings, :livekit_url, :string, null: false, default: ''
    remove_column :leaf_whatsapp_calling_settings, :livekit_api_key, :string, null: false, default: ''
    remove_column :leaf_whatsapp_calling_settings, :livekit_api_secret, :text
    remove_column :leaf_whatsapp_calling_settings, :connector_url, :string, null: false, default: ''
    remove_column :leaf_whatsapp_calling_settings, :connector_token, :text
    remove_column :leaf_whatsapp_calling_settings, :recording_directory, :string, null: false, default: ''
  end
end
