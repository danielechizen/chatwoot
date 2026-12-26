class LeafWhatsappCallingSetting < ApplicationRecord
  self.table_name = 'leaf_whatsapp_calling_settings'

  belongs_to :account

  encrypts :livekit_api_secret if Chatwoot.encryption_configured?
  encrypts :connector_token if Chatwoot.encryption_configured?

  validates :account_id, uniqueness: true
  validates :livekit_url, :livekit_api_key, :connector_url, length: { maximum: 255 }
  validates :recording_directory, length: { maximum: 255 }

  def configured?
    enabled? && livekit_url.present? && livekit_api_key.present? && livekit_api_secret.present? &&
      connector_url.present? && connector_token.present? && recording_directory.present?
  end
end
