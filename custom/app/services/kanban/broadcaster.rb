module Kanban::Broadcaster
  module_function

  def task_updated(task)
    dispatch('kanban.task.updated', task: task)
  end

  def task_deleted(task)
    dispatch('kanban.task.deleted', task: task, task_data: { id: task.id, board_id: task.board_id, account_id: task.account_id })
  end

  def dispatch(event_name, data)
    Rails.configuration.dispatcher.dispatch(event_name, Time.zone.now, data)
  end
end
