require 'rails_helper'

RSpec.describe Rustdesk::ClientConfig do
  let(:setting) do
    Rustdesk::Setting.new(
      hbbs_host: 'rustdesk.example.org',
      public_key: 'wMloYQ1ITxrK/IMDcusccQZC0isjybRA16r9bSDhvqk=',
      session_expiry_minutes: 30
    )
  end

  it 'builds the plaintext config accepted by rustdesk --config' do
    expect(described_class.new(setting).plaintext).to eq(
      'host=rustdesk.example.org,key=wMloYQ1ITxrK/IMDcusccQZC0isjybRA16r9bSDhvqk=,relay=rustdesk.example.org,'
    )
  end

  it 'encodes the same host and key in the RustDesk config string' do
    encoded = described_class.new(setting).encoded
    decoded = Base64.urlsafe_decode64(encoded.reverse)
    payload = JSON.parse(decoded)

    expect(payload).to eq(
      'host' => 'rustdesk.example.org',
      'relay' => 'rustdesk.example.org',
      'api' => '',
      'key' => 'wMloYQ1ITxrK/IMDcusccQZC0isjybRA16r9bSDhvqk='
    )
  end
end
