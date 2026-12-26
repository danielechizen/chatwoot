require 'rails_helper'

RSpec.describe Rustdesk::ConnectUrl do
  let(:setting) do
    Rustdesk::Setting.new(
      hbbs_host: 'rustdesk.example.com',
      public_key: 'public-key-value',
      session_expiry_minutes: 30
    )
  end

  it 'builds a local RustDesk connection URL for the saved server' do
    setting.open_mode = 'local'
    url = described_class.new(setting, '123456789', 'one-time-secret').to_s

    expect(url).to eq(
      'rustdesk://connection/new/123456789@rustdesk.example.com?key=public-key-value&password=one-time-secret'
    )
  end

  it 'builds a web client URL for the saved server' do
    setting.open_mode = 'web'
    url = described_class.new(setting, '123456789', 'one-time-secret').to_s

    expect(url).to eq(
      'https://rustdesk.com/web/#/123456789@rustdesk.example.com?key=public-key-value&password=one-time-secret'
    )
  end
end
