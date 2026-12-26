module Custom::Account
  extend ActiveSupport::Concern

  prepended do
    has_many :kanban_boards, class_name: 'KanbanBoard', dependent: :destroy_async
    has_many :kanban_tasks, class_name: 'KanbanTask', dependent: :destroy_async
  end
end
