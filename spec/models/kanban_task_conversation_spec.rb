require 'rails_helper'

RSpec.describe KanbanTaskConversation do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:board) { create(:kanban_board, account: account) }
  let(:step) { create(:kanban_step, board: board, account: account) }

  it 'creates a card when a conversation starts on a bound inbox' do
    step
    create(:integrations_hook, account: account, app_id: 'kanban', settings: {})
    KanbanBoardInbox.create!(board: board, inbox: inbox, account: account)
    conversation = create(:conversation, account: account, inbox: inbox)

    expect(conversation.reload.kanban_task).to be_present
    expect(conversation.kanban_task.board_id).to eq(board.id)
    expect(conversation.kanban_task.board_step_id).to eq(step.id)
  end

  it 'does not create a card while Kanban is off' do
    step
    KanbanBoardInbox.create!(board: board, inbox: inbox, account: account)
    conversation = create(:conversation, account: account, inbox: inbox)

    expect(conversation.reload.kanban_task).to be_blank
  end
end
