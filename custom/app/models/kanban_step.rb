class KanbanStep < ApplicationRecord
  belongs_to :account
  belongs_to :board, class_name: 'KanbanBoard', inverse_of: :steps
  has_many :tasks, class_name: 'KanbanTask', foreign_key: :board_step_id, inverse_of: :board_step, dependent: :destroy

  validates :name, presence: true
  validates :description, length: { maximum: 120 }, allow_blank: true
  validates :account_id, :board_id, presence: true

  before_validation :assign_account_from_board
  before_create :assign_position

  private

  def assign_account_from_board
    self.account_id ||= board&.account_id
  end

  def assign_position
    return if position.present? && position.positive?

    max_position = board.steps.where.not(id: id).maximum(:position)
    self.position = max_position.to_i + 1
  end
end
