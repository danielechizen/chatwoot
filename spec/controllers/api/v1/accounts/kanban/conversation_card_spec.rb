require 'rails_helper'

RSpec.describe 'Conversation Kanban card', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, account: account, role: :administrator) }
  let(:inbox) { create(:inbox, account: account) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox) }
  let(:board) { create(:kanban_board, account: account, name: 'Sales') }
  let(:step) { create(:kanban_step, board: board, account: account, name: 'Qualified', description: 'Ready to buy') }

  def link_card
    task = create(:kanban_task, board: board, board_step: step, account: account, title: 'Acme',
                                description: 'Call back', priority: 'high')
    create(:kanban_task_conversation, task: task, conversation: conversation, account: account)
    task
  end

  describe 'GET /api/v1/accounts/{account.id}/conversations/:id' do
    it 'returns a null kanban_task when the conversation has no card' do
      get "/api/v1/accounts/#{account.id}/conversations/#{conversation.display_id}",
          headers: { api_access_token: administrator.access_token.token },
          as: :json

      expect(response).to have_http_status(:success)
      body = JSON.parse(response.body, symbolize_names: true)
      expect(body[:kanban_task]).to be_nil
    end

    it 'embeds the card so kanban_move_card and update_kanban_task can read it' do
      task = link_card

      get "/api/v1/accounts/#{account.id}/conversations/#{conversation.display_id}",
          headers: { api_access_token: administrator.access_token.token },
          as: :json

      expect(response).to have_http_status(:success)
      card = JSON.parse(response.body, symbolize_names: true)[:kanban_task]
      expect(card).to include(
        id: task.id,
        board_id: board.id,
        board_step_id: step.id,
        title: 'Acme',
        description: 'Call back',
        priority: 'high',
        status: 'open'
      )
      expect(card[:board][:name]).to eq('Sales')
      expect(card[:contact_name]).to eq(conversation.contact.name)
      expect(card[:channel]).to eq('Website')
    end
  end
end
