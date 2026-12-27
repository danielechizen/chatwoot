require 'rails_helper'

RSpec.describe Leaf::WhatsappCalling::SessionService do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:other_agent) { create(:user, account: account, role: :agent) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:channel) { create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false) }
  let(:inbox) { channel.inbox }
  let(:conversation) { create(:conversation, account: account, inbox: inbox) }
  let(:service) { described_class.new(account) }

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
    create(:inbox_member, inbox: inbox, user: other_agent)
    LeafWhatsappCallingSetting.create!(account: account, enabled: true)
    LeafWhatsappCallingInbox.create!(account: account, inbox: inbox, enabled: true, recording_enabled: true)
  end

  def build_call(status: 'ringing', direction: 'incoming')
    LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      agent: agent,
      provider_call_id: "wacid.#{SecureRandom.hex(4)}",
      direction: direction,
      status: status,
      room_name: "leaf-call-#{SecureRandom.hex(4)}"
    )
  end

  it 'issues a hidden subscribe-only token when an administrator listens' do
    call = build_call(status: 'in_progress')
    payload = service.supervise(call, admin, 'listen')
    decoded = JWT.decode(payload[:token], 'secret', true, algorithm: 'HS256').first

    expect(payload[:hidden]).to be(true)
    expect(payload[:can_publish]).to be(false)
    expect(decoded.dig('video', 'canPublish')).to be(false)
    expect(decoded.dig('video', 'canPublishData')).to be(false)
    expect(decoded.dig('video', 'hidden')).to be(true)
  end

  it 'lets the second agent accept a transfer without changing the Meta call id' do
    call = build_call(status: 'in_progress')
    service.transfer(call, agent, other_agent)
    payload = service.accept_transfer(call.reload, other_agent)

    expect(call.reload.agent_id).to eq(other_agent.id)
    expect(call.provider_call_id).to be_present
    expect(payload[:token]).to be_present
  end

  it 'does not treat a calls webhook as native voice' do
    expect(channel.voice_enabled?).to be(false)
  end

  it 'starts inbound media only after the agent accepts' do
    call = LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      provider_call_id: 'wacid.ringing',
      direction: 'incoming',
      status: 'ringing',
      room_name: 'leaf-call-ringing'
    )
    connector = instance_double(
      Leaf::WhatsappCalling::ConnectorClient,
      prepare_inbound: { 'sdp_answer' => 'v=0' },
      connect_media: { 'ok' => 'true' },
      announce: true
    )
    graph = instance_double(Leaf::WhatsappCalling::GraphClient, accept: true)
    recorder = instance_double(Leaf::WhatsappCalling::Recorder, start: true)
    allow(Leaf::WhatsappCalling::ConnectorClient).to receive(:new).and_return(connector)
    allow(Leaf::WhatsappCalling::GraphClient).to receive(:new).and_return(graph)
    allow(Leaf::WhatsappCalling::Recorder).to receive(:new).and_return(recorder)

    service.accept(call, agent)

    expect(graph).to have_received(:accept).with('wacid.ringing', 'v=0')
    expect(connector).to have_received(:connect_media).with('wacid.ringing')
    expect(call.reload).to have_attributes(status: 'in_progress', agent_id: agent.id)
    expect(call.started_at).to be_present
  end

  it 'returns a new token when the same agent accepts an answered call again' do
    call = build_call(status: 'in_progress')
    connector = instance_double(Leaf::WhatsappCalling::ConnectorClient)
    graph = instance_double(Leaf::WhatsappCalling::GraphClient)
    recorder = instance_double(Leaf::WhatsappCalling::Recorder)
    allow(Leaf::WhatsappCalling::ConnectorClient).to receive(:new).and_return(connector)
    allow(Leaf::WhatsappCalling::GraphClient).to receive(:new).and_return(graph)
    allow(Leaf::WhatsappCalling::Recorder).to receive(:new).and_return(recorder)
    allow(connector).to receive(:prepare_inbound)
    allow(connector).to receive(:connect_media)
    allow(connector).to receive(:announce)
    allow(graph).to receive(:accept)
    allow(recorder).to receive(:start)

    payload = service.accept(call, agent)

    expect(payload[:token]).to be_present
    expect(graph).not_to have_received(:accept)
    expect(connector).not_to have_received(:connect_media)
    expect(recorder).not_to have_received(:start)
  end
end
