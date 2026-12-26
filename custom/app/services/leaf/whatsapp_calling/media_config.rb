module Leaf::WhatsappCalling::MediaConfig
  module_function

  def livekit_url
    ENV.fetch('LEAF_LIVEKIT_URL', '').to_s.strip
  end

  def livekit_api_url
    ENV.fetch('LEAF_LIVEKIT_API_URL', '').to_s.strip.presence || livekit_url
  end

  def livekit_api_key
    ENV.fetch('LEAF_LIVEKIT_API_KEY', '').to_s.strip
  end

  def livekit_api_secret
    ENV.fetch('LEAF_LIVEKIT_API_SECRET', '').to_s
  end

  def connector_url
    ENV.fetch('LEAF_WHATSAPP_CONNECTOR_URL', '').to_s.strip
  end

  def connector_token
    ENV.fetch('LEAF_WHATSAPP_CONNECTOR_TOKEN', '').to_s
  end

  def recording_directory
    ENV.fetch('LEAF_WHATSAPP_RECORDING_DIRECTORY', '').to_s.strip
  end

  def configured?
    livekit_url.present? && livekit_api_key.present? && livekit_api_secret.present? &&
      connector_url.present? && connector_token.present? && recording_directory.present?
  end
end
