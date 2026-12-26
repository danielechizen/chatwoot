class KanbanTask < ApplicationRecord
  PRIORITIES = %w[urgent high medium low].freeze
  STATUSES = %w[open completed cancelled].freeze

  belongs_to :account
  belongs_to :board, class_name: 'KanbanBoard', inverse_of: :tasks
  belongs_to :board_step, class_name: 'KanbanStep', inverse_of: :tasks
  has_many :task_conversations, class_name: 'KanbanTaskConversation', foreign_key: :task_id, inverse_of: :task, dependent: :destroy
  has_many :conversations, through: :task_conversations

  validates :title, presence: true
  validates :account_id, :board_id, :board_step_id, presence: true
  validates :priority, inclusion: { in: PRIORITIES }, allow_blank: true
  validates :status, inclusion: { in: STATUSES }
  validate :step_belongs_to_board
  validate :start_date_not_after_due_date

  before_validation :assign_account_from_board
  before_validation :normalize_blank_priority
  before_create :assign_position
  after_commit :broadcast_change, on: [:create, :update]
  after_commit :broadcast_destroy, on: :destroy

  def conversation_display_ids
    conversations.map(&:display_id)
  end

  private

  def assign_account_from_board
    self.account_id ||= board&.account_id
  end

  def normalize_blank_priority
    self.priority = nil if priority.blank? || priority == 'none'
  end

  def assign_position
    return if position.present? && position.positive?

    max_position = board.tasks.where(board_step_id: board_step_id).where.not(id: id).maximum(:position)
    self.position = max_position.to_i + 1
  end

  def step_belongs_to_board
    return if board_step.blank? || board.blank?
    return if board_step.board_id == board_id

    errors.add(:board_step_id, 'must belong to the same board')
  end

  def start_date_not_after_due_date
    return if start_date.blank? || due_date.blank?
    return if start_date <= due_date

    errors.add(:start_date, 'cannot be after due date')
  end

  def broadcast_change
    Kanban::Broadcaster.task_updated(self)
  end

  def broadcast_destroy
    Kanban::Broadcaster.task_deleted(self)
  end
end
