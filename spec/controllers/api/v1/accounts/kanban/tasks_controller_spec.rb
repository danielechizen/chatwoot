require 'rails_helper'

RSpec.describe 'Kanban Tasks API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, account: account, role: :administrator) }
  let(:board) { create(:kanban_board, account: account) }
  let(:first_step) { create(:kanban_step, board: board, account: account, name: 'New', position: 1) }
  let(:second_step) { create(:kanban_step, board: board, account: account, name: 'Doing', position: 2) }
  let!(:task) { create(:kanban_task, board: board, board_step: first_step, account: account, title: 'Follow up') }
  let!(:other_task) { create(:kanban_task, board: board, board_step: second_step, account: account, title: 'Waiting') }

  describe 'POST /api/v1/accounts/{account.id}/kanban/tasks/:id/move' do
    it 'returns unauthorized without a token' do
      post "/api/v1/accounts/#{account.id}/kanban/tasks/#{task.id}/move",
           params: { board_step_id: second_step.id },
           as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it 'moves the card to the target step' do
      post "/api/v1/accounts/#{account.id}/kanban/tasks/#{task.id}/move",
           headers: { api_access_token: administrator.access_token.token },
           params: { board_step_id: second_step.id },
           as: :json

      expect(response).to have_http_status(:success)
      body = JSON.parse(response.body, symbolize_names: true)
      expect(body[:id]).to eq(task.id)
      expect(body[:board_step_id]).to eq(second_step.id)
      expect(task.reload.board_step_id).to eq(second_step.id)
    end

    it 'inserts the card before another card in the target step' do
      post "/api/v1/accounts/#{account.id}/kanban/tasks/#{task.id}/move",
           headers: { api_access_token: administrator.access_token.token },
           params: { board_step_id: second_step.id, insert_before_task_id: other_task.id },
           as: :json

      expect(response).to have_http_status(:success)
      expect(task.reload.board_step_id).to eq(second_step.id)
      expect(task.position).to be < other_task.reload.position
    end

    it 'rejects a step from another board' do
      foreign_step = create(:kanban_step, account: account)

      post "/api/v1/accounts/#{account.id}/kanban/tasks/#{task.id}/move",
           headers: { api_access_token: administrator.access_token.token },
           params: { board_step_id: foreign_step.id },
           as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(task.reload.board_step_id).to eq(first_step.id)
    end
  end
end
