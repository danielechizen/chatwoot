class Kanban::ConversationLinker
  class Error < StandardError; end

  def self.ensure_card_for(conversation)
    new(conversation).ensure_card
  end

  def self.replace_conversations(task, display_ids)
    new(nil).replace_conversations(task, display_ids)
  end

  def initialize(conversation)
    @conversation = conversation
  end

  def ensure_card
    return if @conversation.blank?
    return unless Kanban::Enabled.call(@conversation.account)
    return if @conversation.kanban_task.present?

    board = board_for_inbox
    return if board.blank?

    step = first_step(board)
    return if step.blank?

    task = board.tasks.create!(
      title: card_title,
      board_step: step,
      account: @conversation.account
    )
    task.task_conversations.create!(conversation: @conversation, account: @conversation.account)
    task
  end

  def replace_conversations(task, display_ids)
    conversations = conversations_for(task.account, display_ids)
    KanbanTaskConversation.transaction do
      task.task_conversations.where.not(conversation_id: conversations.map(&:id)).find_each(&:destroy!)
      conversations.each { |conversation| link_conversation(task, conversation) }
    end
  end

  private

  def board_for_inbox
    binding = KanbanBoardInbox.find_by(inbox_id: @conversation.inbox_id, account_id: @conversation.account_id)
    binding&.board
  end

  def first_step(board)
    board.steps.where(cancelled: false).order(:position, :id).first || board.steps.order(:position, :id).first
  end

  def card_title
    @conversation.contact&.name.presence || "Conversation ##{@conversation.display_id}"
  end

  def conversations_for(account, display_ids)
    ids = Array(display_ids).map(&:to_i).uniq
    conversations = account.conversations.where(display_id: ids).to_a
    missing = ids - conversations.map(&:display_id)
    raise Error, "conversation_ids are invalid: #{missing.join(', ')}" if missing.any?

    conversations
  end

  def link_conversation(task, conversation)
    existing = KanbanTaskConversation.find_by(conversation_id: conversation.id)
    return if existing&.task_id == task.id
    raise Error, 'conversation already linked to another card' if existing.present?

    task.task_conversations.create!(conversation: conversation, account: task.account)
  end
end
