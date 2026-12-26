require 'rails_helper'

RSpec.describe LeafWhatsappCallingInbox do
  let(:account) { create(:account) }
  let(:channel) { create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false) }
  let(:inbox) { channel.inbox }

  it 'is disabled until the account setting, inbox flag, and media env are on' do
    expect(described_class.enabled_for?(inbox)).to be(false)

    LeafWhatsappCallingSetting.create!(account: account, enabled: true)
    described_class.create!(account: account, inbox: inbox, enabled: true)

    expect(described_class.enabled_for?(inbox)).to be(false)

    with_modified_env leaf_media_env do
      expect(described_class.enabled_for?(inbox)).to be(true)
    end
    expect(channel.voice_enabled?).to be(false)
    expect(channel.provider_config['calling_enabled']).to be_blank
  end

  def leaf_media_env
    {
      LEAF_LIVEKIT_URL: 'wss://livekit.example',
      LEAF_LIVEKIT_API_KEY: 'key',
      LEAF_LIVEKIT_API_SECRET: 'secret',
      LEAF_WHATSAPP_CONNECTOR_URL: 'http://connector.example',
      LEAF_WHATSAPP_CONNECTOR_TOKEN: 'token',
      LEAF_WHATSAPP_RECORDING_DIRECTORY: '/tmp/recordings'
    }
  end
end
