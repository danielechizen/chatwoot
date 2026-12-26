module Custom::Conversation
  extend ActiveSupport::Concern

  prepended do
    has_one :kanban_task_conversation, class_name: 'KanbanTaskConversation', dependent: :destroy
    has_one :kanban_task, through: :kanban_task_conversation, source: :task
    after_create_commit :ensure_kanban_card
  end

  def kanban_task_payload
    task = kanban_task
    return if task.blank?

    Kanban::Payload.task(task)
  end

  def notify_kanban_link_change
    dispatcher_dispatch(Events::Types::CONVERSATION_UPDATED)
  end

  private

  def ensure_kanban_card
    Kanban::ConversationLinker.ensure_card_for(self)
  end
end
