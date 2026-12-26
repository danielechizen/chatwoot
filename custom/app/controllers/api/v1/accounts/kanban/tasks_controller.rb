class Api::V1::Accounts::Kanban::TasksController < Api::V1::Accounts::Kanban::BaseController
  before_action :fetch_task, except: [:index, :create]
  before_action :check_authorization

  def index
    tasks = filtered_tasks.includes(:board, :board_step, conversations: [:contact, :inbox]).order(:position, :id)
    render json: { tasks: Kanban::Payload.tasks(tasks) }
  end

  def show
    render json: Kanban::Payload.task(@task)
  end

  def create
    @task = build_task
    persist_task_links(@task)
    render json: Kanban::Payload.task(@task.reload)
  end

  def update
    @task.update!(task_update_params)
    persist_task_links(@task)
    render json: Kanban::Payload.task(@task.reload)
  end

  def destroy
    @task.destroy!
    head :ok
  end

  def move
    moved = Kanban::TaskMover.new(
      task: @task,
      board_step_id: params.require(:board_step_id),
      insert_before_task_id: params[:insert_before_task_id]
    ).perform
    render json: Kanban::Payload.task(moved)
  end

  private

  def fetch_task
    @task = policy_scope(KanbanTask).includes(:board, :board_step, conversations: [:contact, :inbox]).find(params[:id])
  end

  def check_authorization
    authorize(@task || KanbanTask)
  end

  def filtered_tasks
    tasks = policy_scope(KanbanTask)
    tasks = tasks.where(board_id: params[:board_id]) if params[:board_id].present?
    tasks = tasks.where(board_step_id: params[:step_id]) if params[:step_id].present?
    tasks
  end

  def build_task
    attributes = task_create_params
    board = policy_scope(KanbanBoard).find(attributes[:board_id])
    step = board.steps.find(attributes[:board_step_id])
    board.tasks.create!(attributes.except(:conversation_ids, :assigned_agent_ids).merge(board_step: step, account: Current.account))
  end

  def persist_task_links(task)
    attributes = params[:task].presence || params
    task.update!(assigned_agent_ids: Array(attributes[:assigned_agent_ids]).map(&:to_i)) if attributes.key?(:assigned_agent_ids)
    return unless attributes.key?(:conversation_ids)

    Kanban::ConversationLinker.replace_conversations(task, attributes[:conversation_ids])
  end

  def task_create_params
    enveloped_params(
      :task,
      [:board_id, :board_step_id, :title, :description, :priority, :status, :value, :start_date, :due_date,
       { custom_attributes: {}, labels: [], assigned_agent_ids: [], conversation_ids: [] }]
    )
  end

  def task_update_params
    enveloped_params(
      :task,
      [:title, :description, :priority, :status, :value, :start_date, :due_date, :board_step_id,
       { custom_attributes: {}, labels: [], assigned_agent_ids: [] }]
    )
  end
end
