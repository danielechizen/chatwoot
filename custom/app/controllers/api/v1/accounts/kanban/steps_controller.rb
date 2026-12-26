class Api::V1::Accounts::Kanban::StepsController < Api::V1::Accounts::Kanban::BaseController
  before_action :fetch_board
  before_action :fetch_step, except: [:index, :create]
  before_action :check_authorization

  def index
    render json: { steps: @board.steps.order(:position, :id).map { |step| Kanban::Payload.step(step) } }
  end

  def show
    render json: Kanban::Payload.step(@step)
  end

  def create
    @step = @board.steps.create!(step_params.merge(account: Current.account))
    render json: Kanban::Payload.step(@step)
  end

  def update
    @step.update!(step_params)
    render json: Kanban::Payload.step(@step)
  end

  def destroy
    @step.destroy!
    head :ok
  end

  private

  def fetch_board
    @board = policy_scope(KanbanBoard).find(params[:board_id])
  end

  def fetch_step
    @step = @board.steps.find(params[:id])
  end

  def check_authorization
    authorize(@step || KanbanStep)
  end

  def step_params
    enveloped_params(:step, [:name, :description, :color, :cancelled, :position])
  end
end
