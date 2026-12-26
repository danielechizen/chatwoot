class CreateKanbanJoinTables < ActiveRecord::Migration[8.0]
  def change
    create_board_inboxes
    create_board_agents
    create_task_conversations
  end

  private

  def create_board_inboxes
    create_table :kanban_board_inboxes do |t|
      t.bigint :account_id, null: false
      t.bigint :board_id, null: false
      t.bigint :inbox_id, null: false
      t.timestamps
    end
    add_index :kanban_board_inboxes, :account_id
    add_index :kanban_board_inboxes, :board_id
    add_index :kanban_board_inboxes, :inbox_id, unique: true
  end

  def create_board_agents
    create_table :kanban_board_agents do |t|
      t.bigint :account_id, null: false
      t.bigint :board_id, null: false
      t.bigint :user_id, null: false
      t.timestamps
    end
    add_index :kanban_board_agents, :account_id
    add_index :kanban_board_agents, [:board_id, :user_id], unique: true
  end

  def create_task_conversations
    create_table :kanban_task_conversations do |t|
      t.bigint :account_id, null: false
      t.bigint :task_id, null: false
      t.bigint :conversation_id, null: false
      t.timestamps
    end
    add_index :kanban_task_conversations, :account_id
    add_index :kanban_task_conversations, :task_id
    add_index :kanban_task_conversations, :conversation_id, unique: true
  end
end
