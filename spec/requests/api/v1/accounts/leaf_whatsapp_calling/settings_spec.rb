require 'rails_helper'

RSpec.describe 'Leaf WhatsApp calling settings' do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:channel) { create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false) }

  describe 'GET /api/v1/accounts/:account_id/leaf_whatsapp_calling/settings' do
    it 'hides secrets from agents and keeps native calling off' do
      channel
      get "/api/v1/accounts/#{account.id}/leaf_whatsapp_calling/settings", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['configured']).to be(false)
      expect(response.parsed_body).not_to have_key('livekit_api_key')
      expect(channel.reload.voice_enabled?).to be(false)
    end
  end

  describe 'PATCH /api/v1/accounts/:account_id/leaf_whatsapp_calling/settings' do
    it 'lets an administrator save LiveKit settings and an inbox flag' do
      graph = instance_double(Leaf::WhatsappCalling::GraphClient, enable_calling!: true)
      webhook = instance_double(Whatsapp::WebhookSetupService, register_callback: true)
      allow(Leaf::WhatsappCalling::GraphClient).to receive(:new).and_return(graph)
      allow(Whatsapp::WebhookSetupService).to receive(:new).and_return(webhook)

      patch "/api/v1/accounts/#{account.id}/leaf_whatsapp_calling/settings",
            headers: admin.create_new_auth_token,
            params: {
              enabled: true,
              livekit_url: 'wss://livekit.example',
              livekit_api_key: 'key',
              livekit_api_secret: 'secret',
              connector_url: 'http://connector.example',
              connector_token: 'token',
              recording_directory: '/tmp/recordings',
              inboxes: [{ id: channel.inbox.id, enabled: true, recording_enabled: true }]
            },
            as: :json

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['configured']).to be(true)
      expect(LeafWhatsappCallingInbox.enabled_for?(channel.inbox)).to be(true)
      expect(channel.reload.provider_config['calling_enabled']).to be_blank
      expect(account.reload.feature_enabled?('channel_voice')).to be(false)
    end

    it 'rejects an agent update' do
      patch "/api/v1/accounts/#{account.id}/leaf_whatsapp_calling/settings",
            headers: agent.create_new_auth_token,
            params: { enabled: true },
            as: :json

      expect(response).to have_http_status(:unauthorized).or have_http_status(:forbidden)
    end
  end
end
