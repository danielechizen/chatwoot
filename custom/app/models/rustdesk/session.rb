class Rustdesk::Session < ApplicationRecord
  self.table_name = 'rustdesk_sessions'

  belongs_to :account
  belongs_to :conversation
  belongs_to :user

  validates :remote_id, presence: true, length: { maximum: 64 }
  validates :expires_at, presence: true

  scope :active, -> { where(expires_at: Time.current..) }

  def expired?
    expires_at <= Time.current
  end
end
