require 'rails_helper'

RSpec.describe Rustdesk::ClientSetupScripts do
  let(:setting) do
    Rustdesk::Setting.new(
      hbbs_host: 'rustdesk.example.com',
      public_key: 'public-key-value',
      session_expiry_minutes: 30
    )
  end
  let(:scripts) { described_class.new(setting) }
  let(:config) { Rustdesk::ClientConfig.new(setting).encoded }

  it 'writes Windows, Linux, and macOS installers that apply the saved server' do
    expect(scripts.windows).to include("$rustdesk_cfg = '#{config}'")
    expect(scripts.windows).to include('--silent-install')
    expect(scripts.windows).to include('--config $rustdesk_cfg')
    expect(scripts.linux).to include("rustdesk_cfg='#{config}'")
    expect(scripts.linux).to include('--config "$rustdesk_cfg"')
    expect(scripts.macos).to include("rustdesk_cfg='#{config}'")
    expect(scripts.macos).to include('--config "$rustdesk_cfg"')
  end

  it 'does not set a permanent password in the generated scripts' do
    expect(scripts.windows).not_to include('--password')
    expect(scripts.linux).not_to include('--password')
    expect(scripts.macos).not_to include('--password')
  end
end
