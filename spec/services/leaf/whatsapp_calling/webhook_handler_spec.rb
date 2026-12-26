require 'rails_helper'

RSpec.describe Leaf::WhatsappCalling::WebhookHandler do
  let(:account) { create(:account) }
  let(:channel) { create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false) }
  let(:inbox) { channel.inbox }
  let(:setting) { LeafWhatsappCallingSetting.create!(account: account, enabled: true) }
  let(:connector) { instance_double(Leaf::WhatsappCalling::ConnectorClient) }
  let(:graph) { instance_double(Leaf::WhatsappCalling::GraphClient, pre_accept: true, reject: true) }

  around do |example|
    with_modified_env(
      LEAF_LIVEKIT_URL: 'wss://livekit.example',
      LEAF_LIVEKIT_API_KEY: 'key',
      LEAF_LIVEKIT_API_SECRET: 'secret',
      LEAF_WHATSAPP_CONNECTOR_URL: 'http://connector.example',
      LEAF_WHATSAPP_CONNECTOR_TOKEN: 'token',
      LEAF_WHATSAPP_RECORDING_DIRECTORY: '/tmp/recordings'
    ) { example.run }
  end

  before do
    setting
    LeafWhatsappCallingInbox.create!(account: account, inbox: inbox, enabled: true, recording_enabled: true)
    allow(Leaf::WhatsappCalling::ConnectorClient).to receive(:new).and_return(connector)
    allow(Leaf::WhatsappCalling::GraphClient).to receive(:new).and_return(graph)
    allow(connector).to receive(:prepare_inbound).and_return('sdp_answer' => 'v=0')
  end

  it 'creates a ringing call from a Meta connect offer without enabling native voice' do
    params = {
      entry: [
        {
          changes: [
            {
              field: 'calls',
              value: {
                contacts: [{ wa_id: '15551234567', profile: { name: 'Ana' } }],
                calls: [
                  {
                    id: 'wacid.inbound',
                    from: '15551234567',
                    event: 'connect',
                    session: { sdp_type: 'offer', sdp: 'v=0-offer' }
                  }
                ]
              }
            }
          ]
        }
      ]
    }

    described_class.new(account, setting).perform(inbox, params)

    call = LeafWhatsappCall.find_by(provider_call_id: 'wacid.inbound')
    expect(call.status).to eq('ringing')
    expect(call.direction).to eq('incoming')
    expect(graph).to have_received(:pre_accept).with('wacid.inbound', 'v=0')
    expect(channel.voice_enabled?).to be(false)
    expect(channel.provider_config['calling_enabled']).to be_blank
  end
end
