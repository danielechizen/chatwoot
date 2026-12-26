require 'rails_helper'

RSpec.describe Leaf::WhatsappCalling::OutboundStarter do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:channel) { create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false) }
  let(:inbox) { channel.inbox }
  let(:conversation) { create(:conversation, account: account, inbox: inbox) }
  let(:setting) { LeafWhatsappCallingSetting.create!(account: account, enabled: true) }
  let(:graph) { instance_double(Leaf::WhatsappCalling::GraphClient) }
  let(:connector) { instance_double(Leaf::WhatsappCalling::ConnectorClient) }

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
    create(:inbox_member, inbox: inbox, user: agent)
    conversation.contact.update!(phone_number: '+15551234567')
    LeafWhatsappCallingInbox.create!(account: account, inbox: inbox, enabled: true, recording_enabled: true)
    allow(Leaf::WhatsappCalling::GraphClient).to receive(:new).and_return(graph)
    allow(Leaf::WhatsappCalling::ConnectorClient).to receive(:new).and_return(connector)
  end

  it 'sends a permission request and does not start the call when Meta has not allowed start_call' do
    allow(graph).to receive(:call_permission).and_return(
      'actions' => [
        { 'action_name' => 'start_call', 'can_perform_action' => false },
        { 'action_name' => 'send_call_permission_request', 'can_perform_action' => true }
      ]
    )
    allow(graph).to receive(:send_permission_request).and_return('messages' => [{ 'id' => 'wamid.1' }])
    allow(graph).to receive(:initiate)

    expect do
      described_class.new(account, setting).perform(conversation, agent)
    end.to raise_error(Leaf::WhatsappCalling::SessionService::Error, 'permission_required')

    expect(graph).to have_received(:send_permission_request)
    expect(graph).not_to have_received(:initiate)
    expect(LeafWhatsappCall.count).to eq(0)
  end

  it 'waits without sending another request when Meta blocks a new permission request' do
    allow(graph).to receive(:call_permission).and_return(
      'actions' => [
        { 'action_name' => 'start_call', 'can_perform_action' => false },
        { 'action_name' => 'send_call_permission_request', 'can_perform_action' => false }
      ]
    )
    allow(graph).to receive(:send_permission_request)
    allow(graph).to receive(:initiate)

    expect do
      described_class.new(account, setting).perform(conversation, agent)
    end.to raise_error(Leaf::WhatsappCalling::SessionService::Error, 'permission_pending')

    expect(graph).not_to have_received(:send_permission_request)
    expect(graph).not_to have_received(:initiate)
  end

  it 'starts the call only after Meta allows start_call' do
    allow(graph).to receive(:call_permission).and_return(
      'actions' => [{ 'action_name' => 'start_call', 'can_perform_action' => true }]
    )
    allow(graph).to receive(:send_permission_request)
    allow(connector).to receive(:prepare_outbound).and_return('sdp_offer' => 'v=0', 'session_id' => 'sess-1')
    allow(graph).to receive(:initiate).and_return('calls' => [{ 'id' => 'wacid.out' }])
    allow(connector).to receive(:bind_call).and_return(true)

    call = described_class.new(account, setting).perform(conversation, agent)

    expect(call.provider_call_id).to eq('wacid.out')
    expect(call.status).to eq('connecting')
    expect(graph).not_to have_received(:send_permission_request)
    expect(channel.voice_enabled?).to be(false)
  end
end
