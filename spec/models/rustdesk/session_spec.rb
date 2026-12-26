require 'rails_helper'

RSpec.describe Rustdesk::Session do
  let(:account) { create(:account) }
  let(:user) { create(:user, account: account, role: :administrator) }
  let(:conversation) { create(:conversation, account: account) }

  it 'is active until expires_at and expired afterwards' do
    session = described_class.create!(
      account: account,
      conversation: conversation,
      user: user,
      remote_id: '123456789',
      expires_at: 10.minutes.from_now
    )

    expect(session.expired?).to be(false)
    expect(described_class.active).to include(session)

    travel_to(session.expires_at + 1.second) do
      expect(session.expired?).to be(true)
      expect(described_class.active).not_to include(session)
    end
  end
end
