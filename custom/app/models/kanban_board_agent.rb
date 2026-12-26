class KanbanBoardAgent < ApplicationRecord
  belongs_to :account
  belongs_to :board, class_name: 'KanbanBoard', inverse_of: :board_agents
  belongs_to :user

  validates :user_id, uniqueness: { scope: :board_id }
  validates :account_id, :board_id, :user_id, presence: true
  validate :user_belongs_to_account

  before_validation :assign_account_from_board

  private

  def assign_account_from_board
    self.account_id ||= board&.account_id
  end

  def user_belongs_to_account
    return if user.blank? || account_id.blank?
    return if user.account_users.exists?(account_id: account_id)

    errors.add(:user_id, 'must belong to the same account')
  end
end
