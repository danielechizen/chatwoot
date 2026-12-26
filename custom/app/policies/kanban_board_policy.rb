class KanbanBoardPolicy < ApplicationPolicy
  def index?
    agent_or_admin?
  end

  def show?
    agent_or_admin? && visible_board?
  end

  def create?
    administrator?
  end

  def update?
    administrator?
  end

  def destroy?
    administrator?
  end

  def update_inboxes?
    administrator?
  end

  def update_agents?
    administrator?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      boards = scope.where(account_id: account.id)
      return boards if account_user.administrator?

      assigned_ids = KanbanBoardAgent.where(account_id: account.id, user_id: user.id).select(:board_id)
      restricted_ids = KanbanBoardAgent.where(account_id: account.id).select(:board_id)
      boards.where.not(id: restricted_ids).or(boards.where(id: assigned_ids))
    end
  end

  private

  def agent_or_admin?
    account_user.administrator? || account_user.agent?
  end

  def administrator?
    account_user.administrator?
  end

  def visible_board?
    return true if administrator?
    return true if record.board_agents.none?

    record.board_agents.exists?(user_id: user.id)
  end
end
