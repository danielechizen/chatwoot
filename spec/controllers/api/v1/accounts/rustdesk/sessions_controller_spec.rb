require 'rails_helper'

RSpec.describe 'RustDesk remote access sessions', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:conversation) { create(:conversation, account: account) }
  let(:admin_headers) { { api_access_token: admin.access_token.token } }
  let(:session_password) { 'one-time-secret' }

  def configure_rustdesk(expiry_minutes: 30, enabled: true)
    Rustdesk::Setting.create!(
      account: account,
      hbbs_host: 'rustdesk.example.com',
      public_key: 'public-key-value',
      session_expiry_minutes: expiry_minutes,
      enabled: enabled
    )
  end

  def start_remote_session(request_headers = admin_headers)
    with_modified_env(FRONTEND_URL: 'https://app.example.com') do
      post "/api/v1/accounts/#{account.id}/rustdesk/session",
           params: {
             conversation_id: conversation.display_id.to_s,
             remote_id: '123456789',
             password: session_password
           },
           headers: request_headers,
           as: :json
    end
  end

  describe 'POST /api/v1/accounts/:account_id/rustdesk/session' do
    it 'creates a session tied to the account, conversation, and agent' do
      configure_rustdesk(expiry_minutes: 45)

      freeze_time do
        start_remote_session

        expect(response).to have_http_status(:ok)
        session = Rustdesk::Session.last
        expect(session).to have_attributes(
          account_id: account.id,
          conversation_id: conversation.id,
          user_id: admin.id,
          remote_id: '123456789',
          expires_at: 45.minutes.from_now
        )
      end
    end

    it 'returns a connect URL for the agent and keeps the password out of later reads' do
      configure_rustdesk
      start_remote_session

      session_payload = response.parsed_body['session']
      expect(session_payload).not_to have_key('password')
      expect(session_payload['open_mode']).to eq('local')
      expect(session_payload['connect_url']).to eq(
        'rustdesk://connection/new/123456789@rustdesk.example.com?key=public-key-value&password=one-time-secret'
      )

      get "/api/v1/accounts/#{account.id}/rustdesk/session",
          params: { conversation_id: conversation.display_id.to_s },
          headers: admin_headers

      expect(response.parsed_body['session'].keys).not_to include('password', 'connect_url')
      expect(response.body).not_to include(session_password)
    end

    it 'returns a web client URL when remote access opens in a new tab' do
      configure_rustdesk
      Rustdesk::Setting.find_by!(account_id: account.id).update!(open_mode: 'web')

      start_remote_session

      expect(response.parsed_body['session']['open_mode']).to eq('web')
      expect(response.parsed_body['session']['connect_url']).to eq(
        'https://rustdesk.com/web/#/123456789@rustdesk.example.com?key=public-key-value&password=one-time-secret'
      )
    end

    it 'asks the subscriber to accept the connection and keeps the password in a private note' do
      configure_rustdesk

      start_remote_session

      public_message = conversation.messages.outgoing.where(private: false).last
      private_note = conversation.messages.outgoing.where(private: true).last

      expect(public_message.content).to include('Keep RustDesk open and accept the connection')
      expect(public_message.content).to include('https://app.example.com/rustdesk/setup/')
      expect(public_message.content).not_to include('123456789', 'rustdesk.example.com', 'public-key-value', session_password)
      expect(private_note.content).to include(session_password, '123456789')
      expect(private_note.private).to be(true)
    end

    it 'marks the session expired after the configured expiry' do
      configure_rustdesk(expiry_minutes: 15)

      start_remote_session
      session = Rustdesk::Session.last

      travel_to(session.expires_at + 1.second) do
        get "/api/v1/accounts/#{account.id}/rustdesk/session",
            params: { conversation_id: conversation.display_id.to_s },
            headers: admin_headers

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['session']['expired']).to be(true)
        expect(session.reload.expired?).to be(true)
      end
    end

    it 'rejects session creation when RustDesk is not configured' do
      start_remote_session

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq('not_configured')
      expect(Rustdesk::Session.count).to eq(0)
    end

    it 'rejects session creation when remote access is disabled' do
      configure_rustdesk(enabled: false)

      start_remote_session

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq('not_configured')
      expect(Rustdesk::Session.count).to eq(0)
    end

    it 'lets an inbox agent start a session' do
      configure_rustdesk
      create(:inbox_member, user: agent, inbox: conversation.inbox)

      start_remote_session({ api_access_token: agent.access_token.token })

      expect(response).to have_http_status(:ok)
      expect(Rustdesk::Session.last.user_id).to eq(agent.id)
    end
  end
end
