class Kanban::TaskMover
  class Error < StandardError; end

  def initialize(task:, board_step_id:, insert_before_task_id: nil)
    @task = task
    @board_step_id = board_step_id
    @insert_before_task_id = insert_before_task_id
  end

  def perform
    step = @task.board.steps.find_by(id: @board_step_id)
    raise Error, 'board_step_id is invalid' if step.blank?

    KanbanTask.transaction do
      source_step_id = @task.board_step_id
      @task.update!(board_step_id: step.id, status: status_for(step))
      reorder_step(step, source_step_id)
    end

    @task.reload
    Kanban::Broadcaster.task_updated(@task)
    @task
  end

  private

  def status_for(step)
    step.cancelled? ? 'cancelled' : 'open'
  end

  def reorder_step(step, source_step_id)
    siblings = ordered_siblings(step)
    insert_at = insert_index(siblings)
    siblings.insert(insert_at, @task)
    persist_positions(siblings)
    reindex_source_step(source_step_id, step.id)
  end

  def ordered_siblings(step)
    step.tasks.where.not(id: @task.id).order(:position, :id).to_a
  end

  def insert_index(siblings)
    return siblings.length if @insert_before_task_id.blank?

    index = siblings.index { |sibling| sibling.id == @insert_before_task_id.to_i }
    raise Error, 'insert_before_task_id is invalid' if index.nil?

    index
  end

  def persist_positions(tasks)
    tasks.each_with_index do |task, index|
      task.update_column(:position, index + 1) # rubocop:disable Rails/SkipsModelValidations
    end
  end

  def reindex_source_step(source_step_id, target_step_id)
    return if source_step_id == target_step_id

    KanbanTask.where(board_step_id: source_step_id).order(:position, :id).each_with_index do |task, index|
      task.update_column(:position, index + 1) # rubocop:disable Rails/SkipsModelValidations
    end
  end
end
