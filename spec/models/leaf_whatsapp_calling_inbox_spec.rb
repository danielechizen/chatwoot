require 'rails_helper'

RSpec.describe LeafWhatsappCallingInbox do
  let(:account) { create(:account) }
  let(:channel) { create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false) }
  let(:inbox) { channel.inbox }

  it 'is disabled until the account setting and the inbox flag are on' do
    expect(described_class.enabled_for?(inbox)).to be(false)

    LeafWhatsappCallingSetting.create!(
      account: account,
      enabled: true,
      livekit_url: 'wss://livekit.example',
      livekit_api_key: 'key',
      livekit_api_secret: 'secret',
      connector_url: 'http://connector.example',
      connector_token: 'token',
      recording_directory: '/tmp/recordings'
    )
    described_class.create!(account: account, inbox: inbox, enabled: true)

    expect(described_class.enabled_for?(inbox)).to be(true)
    expect(channel.voice_enabled?).to be(false)
    expect(channel.provider_config['calling_enabled']).to be_blank
  end
end
