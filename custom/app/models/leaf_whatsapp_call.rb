class LeafWhatsappCall < ApplicationRecord
  self.table_name = 'leaf_whatsapp_calls'

  DIRECTIONS = %w[incoming outgoing].freeze
  STATUSES = %w[ringing connecting in_progress transferring completed rejected failed].freeze
  OPEN_STATUSES = %w[ringing connecting in_progress transferring].freeze

  belongs_to :account
  belongs_to :inbox
  belongs_to :conversation
  belongs_to :contact
  belongs_to :agent, class_name: 'User', optional: true
  belongs_to :transfer_to_agent, class_name: 'User', optional: true

  validates :provider_call_id, presence: true, uniqueness: true
  validates :room_name, presence: true
  validates :direction, inclusion: { in: DIRECTIONS }
  validates :status, inclusion: { in: STATUSES }

  scope :open_calls, -> { where(status: OPEN_STATUSES) }

  def incoming?
    direction == 'incoming'
  end

  def outgoing?
    direction == 'outgoing'
  end

  def open?
    OPEN_STATUSES.include?(status)
  end

  def in_progress?
    status == 'in_progress'
  end
end
