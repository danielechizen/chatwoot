require 'rails_helper'

RSpec.describe 'RustDesk client setup messages', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:conversation) { create(:conversation, account: account) }

  def configure_rustdesk(enabled: true)
    Rustdesk::Setting.create!(
      account: account,
      hbbs_host: 'rustdesk.example.com',
      public_key: 'public-key-value',
      session_expiry_minutes: 30,
      enabled: enabled
    )
  end

  it 'sends the subscriber a setup link generated from the saved server' do
    configure_rustdesk

    with_modified_env(FRONTEND_URL: 'https://app.example.com') do
      post "/api/v1/accounts/#{account.id}/rustdesk/client_setup",
           params: { conversation_id: conversation.display_id.to_s },
           headers: { api_access_token: admin.access_token.token },
           as: :json
    end

    expect(response).to have_http_status(:ok)
    setup_url = response.parsed_body['setup_url']
    expect(setup_url).to start_with('https://app.example.com/rustdesk/setup/')

    public_message = conversation.messages.outgoing.where(private: false).last
    expect(public_message.content).to include("#{setup_url}/windows.ps1")
    expect(public_message.content).to include("#{setup_url}/linux.sh")
    expect(public_message.content).to include("#{setup_url}/macos.sh")
    expect(public_message.content).not_to include('public-key-value')
  end

  it 'rejects setup when RustDesk is not configured' do
    post "/api/v1/accounts/#{account.id}/rustdesk/client_setup",
         params: { conversation_id: conversation.display_id.to_s },
         headers: { api_access_token: admin.access_token.token },
         as: :json

    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body['error']).to eq('not_configured')
  end

  it 'rejects setup when remote access is disabled' do
    configure_rustdesk(enabled: false)

    post "/api/v1/accounts/#{account.id}/rustdesk/client_setup",
         params: { conversation_id: conversation.display_id.to_s },
         headers: { api_access_token: admin.access_token.token },
         as: :json

    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body['error']).to eq('not_configured')
  end
end
