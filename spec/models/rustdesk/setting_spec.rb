require 'rails_helper'

RSpec.describe Rustdesk::Setting do
  let(:account) { create(:account) }

  it 'starts disabled for a newly saved server' do
    setting = described_class.create!(
      account: account,
      hbbs_host: 'rustdesk.example.com',
      public_key: 'public-key-value',
      session_expiry_minutes: 30
    )

    expect(setting.enabled).to be(false)
    expect(setting.configured?).to be(true)
    expect(setting.available?).to be(false)
  end

  it 'is available only after remote access is enabled' do
    setting = described_class.create!(
      account: account,
      hbbs_host: 'rustdesk.example.com',
      public_key: 'public-key-value',
      session_expiry_minutes: 30,
      enabled: true
    )

    expect(setting.available?).to be(true)
  end
end
