class KanbanTaskPolicy < ApplicationPolicy
  def index?
    agent_or_admin?
  end

  def show?
    agent_or_admin?
  end

  def create?
    agent_or_admin?
  end

  def update?
    agent_or_admin?
  end

  def destroy?
    administrator?
  end

  def move?
    agent_or_admin?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      board_ids = KanbanBoardPolicy::Scope.new(user_context, KanbanBoard.all).resolve.select(:id)
      scope.where(account_id: account.id, board_id: board_ids)
    end
  end

  private

  def agent_or_admin?
    account_user.administrator? || account_user.agent?
  end

  def administrator?
    account_user.administrator?
  end
end
