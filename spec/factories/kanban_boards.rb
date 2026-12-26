FactoryBot.define do
  factory :kanban_board, class: 'KanbanBoard' do
    account
    sequence(:name) { |n| "Board #{n}" }
  end

  factory :kanban_step, class: 'KanbanStep' do
    board factory: :kanban_board
    account { board.account }
    sequence(:name) { |n| "Step #{n}" }
  end

  factory :kanban_task, class: 'KanbanTask' do
    board factory: :kanban_board
    account { board.account }
    board_step { association :kanban_step, board: board, account: account }
    sequence(:title) { |n| "Card #{n}" }
  end

  factory :kanban_board_inbox, class: 'KanbanBoardInbox' do
    board factory: :kanban_board
    account { board.account }
    inbox { association :inbox, account: account }
  end

  factory :kanban_task_conversation, class: 'KanbanTaskConversation' do
    task factory: :kanban_task
    account { task.account }
    conversation { association :conversation, account: account }
  end
end
