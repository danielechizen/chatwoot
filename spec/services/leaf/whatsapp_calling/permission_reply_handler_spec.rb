require 'rails_helper'

RSpec.describe Leaf::WhatsappCalling::PermissionReplyHandler do
  let(:account) { create(:account) }
  let(:channel) { create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false) }
  let(:inbox) { channel.inbox }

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
    LeafWhatsappCallingSetting.create!(account: account, enabled: true)
    LeafWhatsappCallingInbox.create!(account: account, inbox: inbox, enabled: true, recording_enabled: true)
  end

  it 'records an accepted permission reply so the agent can place the call again' do
    params = {
      entry: [
        {
          changes: [
            {
              field: 'messages',
              value: {
                messages: [
                  {
                    from: '15551234567',
                    interactive: {
                      type: 'call_permission_reply',
                      call_permission_reply: { response: 'accept', is_permanent: false }
                    }
                  }
                ]
              }
            }
          ]
        }
      ]
    }

    described_class.new.perform(inbox, params)

    conversation = inbox.conversations.last
    expect(conversation.messages.last.content).to eq(I18n.t('leaf_whatsapp_calling.permission_accepted'))
    expect(conversation.messages.last.message_type).to eq('activity')
    expect(channel.voice_enabled?).to be(false)
  end

  it 'writes the permission reply in the account locale' do
    account.update!(locale: 'pt_BR')
    params = {
      entry: [
        {
          changes: [
            {
              field: 'messages',
              value: {
                messages: [
                  {
                    from: '15551234567',
                    interactive: {
                      type: 'call_permission_reply',
                      call_permission_reply: { response: 'accept', is_permanent: false }
                    }
                  }
                ]
              }
            }
          ]
        }
      ]
    }

    described_class.new.perform(inbox, params)

    expect(inbox.conversations.last.messages.last.content).to eq(
      'O contato autorizou ligações WhatsApp. Faça a ligação de novo para começar.'
    )
  end
end
