class Kanban::BoardBinder
  class Error < StandardError; end

  def self.replace_inboxes(board, inbox_ids)
    new(board).replace_inboxes(inbox_ids)
  end

  def self.replace_agents(board, agent_ids)
    new(board).replace_agents(agent_ids)
  end

  def initialize(board)
    @board = board
  end

  def replace_inboxes(inbox_ids)
    ids = Array(inbox_ids).map(&:to_i).uniq
    inboxes = @board.account.inboxes.where(id: ids)
    raise Error, 'inbox_ids are invalid' if inboxes.size != ids.size

    KanbanBoardInbox.transaction do
      @board.board_inboxes.where.not(inbox_id: ids).find_each(&:destroy!)
      ids.each { |inbox_id| bind_inbox(inbox_id) }
    end
  end

  def replace_agents(agent_ids)
    ids = Array(agent_ids).map(&:to_i).uniq
    users = @board.account.users.where(id: ids)
    raise Error, 'agent_ids are invalid' if users.size != ids.size

    KanbanBoardAgent.transaction do
      @board.board_agents.where.not(user_id: ids).find_each(&:destroy!)
      ids.each { |user_id| @board.board_agents.find_or_create_by!(user_id: user_id, account: @board.account) }
    end
  end

  private

  def bind_inbox(inbox_id)
    existing = KanbanBoardInbox.find_by(inbox_id: inbox_id)
    return if existing&.board_id == @board.id
    raise Error, 'inbox already bound to another board' if existing.present?

    @board.board_inboxes.create!(inbox_id: inbox_id, account: @board.account)
  end
end
