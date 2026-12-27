require 'rails_helper'

RSpec.describe 'Leaf WhatsApp calling history' do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:channel) { create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false) }
  let(:inbox) { channel.inbox }
  let(:conversation) { create(:conversation, account: account, inbox: inbox) }

  def create_call(status:)
    LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      agent: admin,
      provider_call_id: "wacid.#{SecureRandom.hex(4)}",
      direction: 'incoming',
      status: status,
      room_name: "leaf-call-#{SecureRandom.hex(4)}",
      started_at: 2.minutes.ago,
      ended_at: status == 'completed' ? Time.current : nil
    )
  end

  it 'lists Leaf call history without using the native Call model' do
    create_call(status: 'completed')
    create_call(status: 'in_progress')

    get "/api/v1/accounts/#{account.id}/leaf_whatsapp_calling/calls",
        params: { history: true },
        headers: admin.create_new_auth_token

    expect(response).to have_http_status(:success)
    expect(response.parsed_body['payload'].size).to eq(2)
    expect(response.parsed_body['meta']['count']).to eq(2)
    expect(response.parsed_body['payload'].first).to include('contact', 'inbox', 'conversation', 'direction', 'status')
    expect(account.reload.feature_enabled?('channel_voice')).to be(false)
    expect(channel.provider_config['calling_enabled']).to be_blank
  end

  it 'filters missed incoming calls in the Leaf history' do
    create_call(status: 'completed')
    missed = create_call(status: 'rejected')

    get "/api/v1/accounts/#{account.id}/leaf_whatsapp_calling/calls",
        params: { history: true, activity: 'missed' },
        headers: admin.create_new_auth_token

    expect(response).to have_http_status(:success)
    expect(response.parsed_body['payload'].map { |item| item['id'] }).to eq([missed.id])
    expect(response.parsed_body['payload'].first['contact']).to include('name', 'phone_number')
  end

  it 'keeps the open-call list for the conversation header' do
    create_call(status: 'completed')
    open_call = create_call(status: 'in_progress')

    get "/api/v1/accounts/#{account.id}/leaf_whatsapp_calling/calls",
        headers: admin.create_new_auth_token

    expect(response.parsed_body.map { |item| item['id'] }).to eq([open_call.id])
  end

  it 'keeps a ringing inbound call on the open-call list for the dashboard card' do
    ringing = LeafWhatsappCall.create!(
      account: account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      provider_call_id: 'wacid.ringing-open',
      direction: 'incoming',
      status: 'ringing',
      room_name: 'leaf-call-ringing-open'
    )

    get "/api/v1/accounts/#{account.id}/leaf_whatsapp_calling/calls",
        headers: admin.create_new_auth_token

    expect(response.parsed_body.map { |item| item['id'] }).to eq([ringing.id])
    expect(response.parsed_body.first['status']).to eq('ringing')
  end
end
