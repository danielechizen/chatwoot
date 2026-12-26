class LeafWhatsappCallingSetting < ApplicationRecord
  self.table_name = 'leaf_whatsapp_calling_settings'

  belongs_to :account

  validates :account_id, uniqueness: true

  def configured?
    enabled? && Leaf::WhatsappCalling::MediaConfig.configured?
  end

  def livekit_url
    Leaf::WhatsappCalling::MediaConfig.livekit_url
  end

  def livekit_api_url
    Leaf::WhatsappCalling::MediaConfig.livekit_api_url
  end

  def livekit_api_key
    Leaf::WhatsappCalling::MediaConfig.livekit_api_key
  end

  def livekit_api_secret
    Leaf::WhatsappCalling::MediaConfig.livekit_api_secret
  end

  def connector_url
    Leaf::WhatsappCalling::MediaConfig.connector_url
  end

  def connector_token
    Leaf::WhatsappCalling::MediaConfig.connector_token
  end

  def recording_directory
    Leaf::WhatsappCalling::MediaConfig.recording_directory
  end
end
