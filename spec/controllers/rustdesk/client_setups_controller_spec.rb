require 'rails_helper'

RSpec.describe 'RustDesk client setup', type: :request do
  let(:account) { create(:account) }
  let(:setting) do
    Rustdesk::Setting.create!(
      account: account,
      hbbs_host: 'rustdesk.example.com',
      public_key: 'public-key-value',
      session_expiry_minutes: 30,
      enabled: true
    )
  end
  let(:token) { Rustdesk::ClientSetupToken.generate(account.id) }

  it 'shows the setup page for a signed account token' do
    setting

    get "/rustdesk/setup/#{token}"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('windows.ps1')
    expect(response.body).to include('linux.sh')
    expect(response.body).to include('macos.sh')
    expect(response.body).to include('Install RustDesk')
  end

  it 'shows the setup page in the account locale' do
    setting
    account.update!(locale: 'pt_BR')

    get "/rustdesk/setup/#{token}"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Instalar o RustDesk')
    expect(response.body).to include('lang="pt_BR"')
  end

  it 'serves a generated script with the saved host and public key' do
    setting

    get "/rustdesk/setup/#{token}/linux.sh"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("rustdesk_cfg='#{Rustdesk::ClientConfig.new(setting).encoded}'")
    expect(response.body).to include('--config "$rustdesk_cfg"')
    expect(response.body).not_to include('--password')
  end

  it 'rejects an invalid token' do
    setting

    get '/rustdesk/setup/not-a-token'

    expect(response).to have_http_status(:not_found)
  end
end
