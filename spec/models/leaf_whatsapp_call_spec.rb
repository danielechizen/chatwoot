require 'rails_helper'

RSpec.describe LeafWhatsappCall do
  let(:account) { create(:account) }
  let(:channel) { create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false) }
  let(:inbox) { channel.inbox }
  let(:conversation) { create(:conversation, account: account, inbox: inbox) }

  it 'stays open while the call is in progress' do
    call = described_class.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      provider_call_id: 'wacid.test',
      direction: 'incoming',
      status: 'in_progress',
      room_name: 'leaf-call-1'
    )

    expect(call.open?).to be(true)
    expect(call.in_progress?).to be(true)
  end
end
