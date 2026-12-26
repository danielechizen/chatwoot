class CreateKanbanTables < ActiveRecord::Migration[8.0]
  def change
    create_boards
    create_steps
    create_tasks
  end

  private

  def create_boards
    create_table :kanban_boards do |t|
      t.bigint :account_id, null: false
      t.string :name, null: false
      t.text :description
      t.timestamps
    end
    add_index :kanban_boards, :account_id
  end

  def create_steps
    create_table :kanban_steps do |t|
      t.bigint :account_id, null: false
      t.bigint :board_id, null: false
      t.string :name, null: false
      t.string :description, limit: 120
      t.string :color, default: '#1f93ff', null: false
      t.boolean :cancelled, default: false, null: false
      t.integer :position, default: 0, null: false
      t.timestamps
    end
    add_index :kanban_steps, :account_id
    add_index :kanban_steps, [:board_id, :position]
  end

  def create_tasks
    create_table :kanban_tasks do |t|
      t.bigint :account_id, null: false
      t.bigint :board_id, null: false
      t.bigint :board_step_id, null: false
      t.string :title, null: false
      t.text :description
      t.string :priority
      t.string :status, default: 'open', null: false
      t.decimal :value, precision: 12, scale: 2
      t.datetime :start_date
      t.datetime :due_date
      t.jsonb :custom_attributes, default: {}, null: false
      t.jsonb :labels, default: [], null: false
      t.jsonb :assigned_agent_ids, default: [], null: false
      t.integer :position, default: 0, null: false
      t.timestamps
    end
    add_index :kanban_tasks, :account_id
    add_index :kanban_tasks, [:board_id, :board_step_id, :position]
  end
end
