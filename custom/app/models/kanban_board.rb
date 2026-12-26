class KanbanBoard < ApplicationRecord
  belongs_to :account
  has_many :tasks, class_name: 'KanbanTask', foreign_key: :board_id, inverse_of: :board, dependent: :destroy
  has_many :steps, class_name: 'KanbanStep', foreign_key: :board_id, inverse_of: :board, dependent: :destroy
  has_many :board_inboxes, class_name: 'KanbanBoardInbox', foreign_key: :board_id, inverse_of: :board, dependent: :destroy
  has_many :board_agents, class_name: 'KanbanBoardAgent', foreign_key: :board_id, inverse_of: :board, dependent: :destroy
  has_many :inboxes, through: :board_inboxes
  has_many :agents, through: :board_agents, source: :user

  validates :name, presence: true
  validates :account_id, presence: true

  def inbox_ids
    board_inboxes.map(&:inbox_id)
  end

  def agent_ids
    board_agents.map(&:user_id)
  end
end
