class Rustdesk::Setting < ApplicationRecord
  self.table_name = 'rustdesk_settings'

  DEFAULT_EXPIRY_MINUTES = 30
  MIN_EXPIRY_MINUTES = 5
  MAX_EXPIRY_MINUTES = 480
  OPEN_MODES = %w[local web].freeze
  DEFAULT_OPEN_MODE = 'local'.freeze

  belongs_to :account

  HOST_FORMAT = /\A[A-Za-z0-9](?:[A-Za-z0-9.-]*[A-Za-z0-9])?(?::\d{1,5})?\z/
  PUBLIC_KEY_FORMAT = %r{\A[A-Za-z0-9+/=_-]+\z}

  validates :account_id, uniqueness: true
  validates :hbbs_host, presence: true, length: { maximum: 255 }, format: { with: HOST_FORMAT }
  validates :public_key, presence: true, length: { maximum: 255 }, format: { with: PUBLIC_KEY_FORMAT }
  validates :session_expiry_minutes,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: MIN_EXPIRY_MINUTES,
              less_than_or_equal_to: MAX_EXPIRY_MINUTES
            }
  validates :open_mode, inclusion: { in: OPEN_MODES }

  def configured?
    hbbs_host.present? && public_key.present? && session_expiry_minutes.present?
  end

  def available?
    enabled? && configured?
  end

  def web_client?
    open_mode == 'web'
  end
end
