class Api::V1::Accounts::Kanban::BoardsController < Api::V1::Accounts::Kanban::BaseController
  before_action :fetch_board, except: [:index, :create]
  before_action :check_authorization

  def index
    boards = policy_scope(KanbanBoard).includes(:steps, :board_inboxes, :board_agents).order(:id)
    render json: boards.map { |board| Kanban::Payload.board(board) }
  end

  def show
    render json: Kanban::Payload.board(@board)
  end

  def create
    @board = Current.account.kanban_boards.create!(board_params)
    render json: Kanban::Payload.board(@board)
  end

  def update
    @board.update!(board_params)
    render json: Kanban::Payload.board(@board.reload)
  end

  def destroy
    @board.destroy!
    head :ok
  end

  def update_inboxes
    Kanban::BoardBinder.replace_inboxes(@board, params[:inbox_ids])
    render json: Kanban::Payload.board(@board.reload)
  end

  def update_agents
    Kanban::BoardBinder.replace_agents(@board, params[:agent_ids])
    render json: Kanban::Payload.board(@board.reload)
  end

  private

  def fetch_board
    @board = policy_scope(KanbanBoard).find(params[:id])
  end

  def check_authorization
    authorize(@board || KanbanBoard)
  end

  def board_params
    enveloped_params(:board, [:name, :description])
  end
end
