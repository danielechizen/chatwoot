class KanbanBoardInbox < ApplicationRecord
  belongs_to :account
  belongs_to :board, class_name: 'KanbanBoard', inverse_of: :board_inboxes
  belongs_to :inbox

  validates :inbox_id, uniqueness: true
  validates :account_id, :board_id, :inbox_id, presence: true
  validate :inbox_belongs_to_account

  before_validation :assign_account_from_board

  private

  def assign_account_from_board
    self.account_id ||= board&.account_id
  end

  def inbox_belongs_to_account
    return if inbox.blank? || account_id.blank?
    return if inbox.account_id == account_id

    errors.add(:inbox_id, 'must belong to the same account')
  end
end
