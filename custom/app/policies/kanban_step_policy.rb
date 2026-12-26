class KanbanStepPolicy < ApplicationPolicy
  def index?
    agent_or_admin?
  end

  def show?
    agent_or_admin?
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

  private

  def agent_or_admin?
    account_user.administrator? || account_user.agent?
  end

  def administrator?
    account_user.administrator?
  end
end
