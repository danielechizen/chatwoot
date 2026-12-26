class KanbanTaskConversation < ApplicationRecord
  belongs_to :account
  belongs_to :task, class_name: 'KanbanTask', inverse_of: :task_conversations
  belongs_to :conversation

  validates :conversation_id, uniqueness: true
  validates :account_id, :task_id, :conversation_id, presence: true
  validate :conversation_belongs_to_account

  before_validation :assign_account_from_task
  after_commit :dispatch_conversation_updated

  private

  def assign_account_from_task
    self.account_id ||= task&.account_id
  end

  def conversation_belongs_to_account
    return if conversation.blank? || account_id.blank?
    return if conversation.account_id == account_id

    errors.add(:conversation_id, 'must belong to the same account')
  end

  def dispatch_conversation_updated
    return if conversation.blank?

    conversation.notify_kanban_link_change
  end
end
