require 'rails_helper'

RSpec.describe Leaf::WhatsappCalling::PublishRecordingJob do
  let(:account) { create(:account) }
  let(:channel) { create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false) }
  let(:inbox) { channel.inbox }
  let(:conversation) { create(:conversation, account: account, inbox: inbox) }
  let(:recording_path) { Rails.root.join('tmp/leaf-call-recording.ogg') }

  around do |example|
    with_modified_env(
      LEAF_LIVEKIT_URL: 'wss://livekit.example',
      LEAF_LIVEKIT_API_KEY: 'key',
      LEAF_LIVEKIT_API_SECRET: 'secret',
      LEAF_WHATSAPP_CONNECTOR_URL: 'http://connector.example',
      LEAF_WHATSAPP_CONNECTOR_TOKEN: 'token',
      LEAF_WHATSAPP_RECORDING_DIRECTORY: recording_path.dirname.to_s
    ) { example.run }
  end

  before do
    FileUtils.mkdir_p(recording_path.dirname)
    File.binwrite(recording_path, 'OggSfake')
    LeafWhatsappCallingSetting.create!(account: account, enabled: true)
  end

  after do
    FileUtils.rm_f(recording_path)
  end

  it 'attaches the recording as an audio message on the conversation' do
    call = LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      provider_call_id: 'wacid.record',
      direction: 'incoming',
      status: 'completed',
      room_name: 'leaf-call-recording',
      recording_path: recording_path.to_s,
      started_at: 1.minute.ago,
      ended_at: Time.current
    )

    described_class.perform_now(call.id)

    message = conversation.messages.order(:id).last
    blob = message.attachments.first.file.blob
    expect(conversation.messages.count).to eq(1)
    expect(message.attachments.first.file_type).to eq('audio')
    expect(message.message_type).to eq('incoming')
    expect(message.sender).to eq(conversation.contact)
    expect(blob.service.exist?(blob.key)).to be(true)
  end

  it 'places an outgoing call recording on the agent side' do
    agent = create(:user, account: account, name: 'Carlos')
    call = LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      agent: agent,
      provider_call_id: 'wacid.record-out',
      direction: 'outgoing',
      status: 'completed',
      room_name: 'leaf-call-recording',
      recording_path: recording_path.to_s,
      started_at: 1.minute.ago,
      ended_at: Time.current
    )

    described_class.perform_now(call.id)

    message = conversation.messages.order(:id).last
    expect(message.message_type).to eq('outgoing')
    expect(message.sender).to eq(agent)
  end

  it 'reattaches the recording when the blob is missing from storage' do
    call = LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      provider_call_id: 'wacid.record-repair',
      direction: 'incoming',
      status: 'completed',
      room_name: 'leaf-call-recording',
      recording_path: recording_path.to_s,
      started_at: 1.minute.ago,
      ended_at: Time.current
    )

    described_class.perform_now(call.id)
    message = conversation.messages.order(:id).last
    blob = message.attachments.first.file.blob
    blob.service.delete(blob.key)
    expect(blob.service.exist?(blob.key)).to be(false)

    described_class.perform_now(call.id)

    repaired = conversation.messages.order(:id).last.attachments.first.file.blob
    expect(conversation.messages.count).to eq(1)
    expect(repaired.service.exist?(repaired.key)).to be(true)
  end

  it 'retries when the egress file is not on disk yet' do
    livekit = instance_double(Leaf::WhatsappCalling::LivekitClient, egress_file_path: nil)
    allow(Leaf::WhatsappCalling::LivekitClient).to receive(:new).and_return(livekit)

    call = LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      provider_call_id: 'wacid.pending',
      direction: 'incoming',
      status: 'completed',
      room_name: 'leaf-call-pending',
      egress_id: 'EG_pending',
      recording_path: recording_path.dirname.join('missing.ogg').to_s,
      started_at: 1.minute.ago,
      ended_at: Time.current
    )

    expect { described_class.new.perform(call.id) }.to raise_error(Leaf::WhatsappCalling::PublishRecordingJob::RecordingNotReady)
    expect(conversation.messages.count).to eq(0)
  end

  it 'writes an unanswered caption without a recording failure note' do
    call = LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      provider_call_id: 'wacid.missed',
      direction: 'incoming',
      status: 'rejected',
      room_name: 'leaf-call-missed',
      ended_at: Time.current
    )

    described_class.perform_now(call.id)

    expect(conversation.messages.count).to eq(1)
    expect(conversation.messages.last.content).to eq(
      I18n.t('leaf_whatsapp_calling.missed_caption', direction: 'incoming')
    )
    expect(conversation.messages.last.message_type).to eq('incoming')
    expect(conversation.messages.last.sender).to eq(conversation.contact)
    expect(conversation.messages.last.content).not_to include(I18n.t('leaf_whatsapp_calling.unknown_agent'))
  end

  it 'does not duplicate the unanswered caption when the job runs again' do
    call = LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      provider_call_id: 'wacid.missed-again',
      direction: 'incoming',
      status: 'rejected',
      room_name: 'leaf-call-missed-again',
      ended_at: Time.current
    )

    described_class.perform_now(call.id)
    described_class.perform_now(call.id)

    expect(conversation.messages.count).to eq(1)
    expect(conversation.messages.last.sender).to eq(conversation.contact)
  end

  it 'moves an existing incoming recording to the contact side' do
    call = LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      provider_call_id: 'wacid.record-side',
      direction: 'incoming',
      status: 'completed',
      room_name: 'leaf-call-recording',
      recording_path: recording_path.to_s,
      started_at: 1.minute.ago,
      ended_at: Time.current
    )
    message = conversation.messages.create!(
      account_id: account.id,
      inbox_id: inbox.id,
      message_type: :incoming,
      content: 'Ligação WhatsApp'
    )
    File.open(recording_path) do |file|
      message.attachments.create!(
        account_id: account.id,
        file_type: :audio,
        file: { io: file, filename: 'leaf-call-recording.ogg', content_type: 'audio/ogg' }
      )
    end

    described_class.perform_now(call.id)

    message = conversation.messages.order(:id).last
    expect(conversation.messages.count).to eq(1)
    expect(message.message_type).to eq('incoming')
    expect(message.sender).to eq(conversation.contact)
  end

  it 'writes the unanswered caption in the account locale' do
    account.update!(locale: 'pt_BR')
    call = LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      provider_call_id: 'wacid.missed-pt',
      direction: 'incoming',
      status: 'rejected',
      room_name: 'leaf-call-missed-pt',
      ended_at: Time.current
    )

    described_class.perform_now(call.id)

    expect(conversation.messages.last.content).to eq('Ligação WhatsApp (recebida) não atendida.')
  end

  it 'writes the recording caption in the account locale' do
    account.update!(locale: 'pt_BR')
    agent = create(:user, account: account, name: 'Carlos')
    started_at = Time.zone.parse('2026-12-27 03:18:00')
    call = LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      agent: agent,
      provider_call_id: 'wacid.record-pt',
      direction: 'incoming',
      status: 'completed',
      room_name: 'leaf-call-recording-pt',
      recording_path: recording_path.to_s,
      started_at: started_at,
      ended_at: started_at + 14.seconds
    )

    described_class.perform_now(call.id)

    expect(conversation.messages.order(:id).first.content).to eq(
      'Ligação WhatsApp (recebida), 14s, agente Carlos.'
    )
  end

  it 'writes the recording failure note in the account locale' do
    account.update!(locale: 'pt_BR')
    call = LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      provider_call_id: 'wacid.failed-pt',
      direction: 'incoming',
      status: 'completed',
      room_name: 'leaf-call-failed-pt',
      started_at: 14.seconds.ago,
      ended_at: Time.current
    )

    described_class.perform_now(call.id)

    expect(conversation.messages.order(:id).last.content).to eq(
      'Não foi possível anexar a gravação da ligação WhatsApp.'
    )
  end
end
