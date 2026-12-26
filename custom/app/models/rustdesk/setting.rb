class Rustdesk::Setting < ApplicationRecord
  self.table_name = 'rustdesk_settings'

  DEFAULT_EXPIRY_MINUTES = 30
  MIN_EXPIRY_MINUTES = 5
  MAX_EXPIRY_MINUTES = 480

  belongs_to :account

  validates :account_id, uniqueness: true
  validates :hbbs_host, presence: true, length: { maximum: 255 }
  validates :public_key, presence: true, length: { maximum: 255 }
  validates :session_expiry_minutes,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: MIN_EXPIRY_MINUTES,
              less_than_or_equal_to: MAX_EXPIRY_MINUTES
            }

  def configured?
    hbbs_host.present? && public_key.present? && session_expiry_minutes.present?
  end
end
