require 'rails_helper'

RSpec.describe 'RustDesk remote access settings', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:agent) { create(:user, account: account, role: :agent) }

  describe 'GET /api/v1/accounts/:account_id/rustdesk/settings' do
    it 'keeps remote access disabled when the account has no saved settings' do
      get "/api/v1/accounts/#{account.id}/rustdesk/settings",
          headers: { api_access_token: admin.access_token.token }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['enabled']).to be(false)
      expect(response.parsed_body['configured']).to be(false)
    end

    it 'keeps remote access disabled for an existing saved server until an administrator enables it' do
      Rustdesk::Setting.create!(
        account: account,
        hbbs_host: 'rustdesk.example.com',
        public_key: 'public-key-value',
        session_expiry_minutes: 30
      )

      get "/api/v1/accounts/#{account.id}/rustdesk/settings",
          headers: { api_access_token: admin.access_token.token }

      expect(response).to have_http_status(:ok)
      expect(Rustdesk::Setting.find_by!(account_id: account.id).enabled).to be(false)
      expect(response.parsed_body['enabled']).to be(false)
      expect(response.parsed_body['configured']).to be(true)
    end
  end

  describe 'PATCH /api/v1/accounts/:account_id/rustdesk/settings' do
    it 'stores the ID server, public key, and session expiry' do
      patch "/api/v1/accounts/#{account.id}/rustdesk/settings",
            params: {
              hbbs_host: 'rustdesk.example.com',
              public_key: 'public-key-value',
              session_expiry_minutes: 20,
              open_mode: 'web'
            },
            headers: { api_access_token: admin.access_token.token },
            as: :json

      expect(response).to have_http_status(:ok)
      setting = Rustdesk::Setting.find_by!(account_id: account.id)
      expect(setting.hbbs_host).to eq('rustdesk.example.com')
      expect(setting.public_key).to eq('public-key-value')
      expect(setting.session_expiry_minutes).to eq(20)
      expect(setting.open_mode).to eq('web')
      expect(response.parsed_body['configured']).to be(true)
    end

    it 'enables remote access when an administrator turns the setting on' do
      patch "/api/v1/accounts/#{account.id}/rustdesk/settings",
            params: {
              enabled: true,
              hbbs_host: 'rustdesk.example.com',
              public_key: 'public-key-value',
              session_expiry_minutes: 20
            },
            headers: { api_access_token: admin.access_token.token },
            as: :json

      expect(response).to have_http_status(:ok)
      expect(Rustdesk::Setting.find_by!(account_id: account.id).enabled).to be(true)
      expect(response.parsed_body['enabled']).to be(true)
    end

    it 'disables remote access when an administrator turns the setting off' do
      Rustdesk::Setting.create!(
        account: account,
        hbbs_host: 'rustdesk.example.com',
        public_key: 'public-key-value',
        session_expiry_minutes: 30,
        enabled: true
      )

      patch "/api/v1/accounts/#{account.id}/rustdesk/settings",
            params: {
              enabled: false,
              hbbs_host: 'rustdesk.example.com',
              public_key: 'public-key-value',
              session_expiry_minutes: 30
            },
            headers: { api_access_token: admin.access_token.token },
            as: :json

      expect(response).to have_http_status(:ok)
      expect(Rustdesk::Setting.find_by!(account_id: account.id).enabled).to be(false)
      expect(response.parsed_body['enabled']).to be(false)
    end

    it 'returns the generated client setup link to an administrator' do
      with_modified_env(FRONTEND_URL: 'https://app.example.com') do
        patch "/api/v1/accounts/#{account.id}/rustdesk/settings",
              params: {
                hbbs_host: 'rustdesk.example.com',
                public_key: 'public-key-value',
                session_expiry_minutes: 20
              },
              headers: { api_access_token: admin.access_token.token },
              as: :json
      end

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['client_setup_url']).to start_with('https://app.example.com/rustdesk/setup/')
    end

    it 'does not return the public key to an agent' do
      Rustdesk::Setting.create!(
        account: account,
        hbbs_host: 'rustdesk.example.com',
        public_key: 'public-key-value',
        session_expiry_minutes: 30
      )

      get "/api/v1/accounts/#{account.id}/rustdesk/settings",
          headers: { api_access_token: agent.access_token.token }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq('configured' => true, 'enabled' => false, 'open_mode' => 'local')
      expect(response.body).not_to include('public-key-value')
    end

    it 'rejects settings updates from an agent' do
      patch "/api/v1/accounts/#{account.id}/rustdesk/settings",
            params: {
              hbbs_host: 'rustdesk.example.com',
              public_key: 'public-key-value',
              session_expiry_minutes: 20
            },
            headers: { api_access_token: agent.access_token.token },
            as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(Rustdesk::Setting.count).to eq(0)
    end
  end
end
