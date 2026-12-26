module Kanban::Payload
  module_function

  def board(board)
    {
      id: board.id,
      name: board.name,
      description: board.description,
      inbox_ids: board.inbox_ids,
      agent_ids: board.agent_ids,
      steps: board.steps.sort_by(&:position).map { |step| step_summary(step) },
      created_at: board.created_at&.iso8601,
      updated_at: board.updated_at&.iso8601
    }
  end

  def step(step)
    {
      id: step.id,
      board_id: step.board_id,
      name: step.name,
      description: step.description,
      color: step.color,
      cancelled: step.cancelled,
      position: step.position,
      created_at: step.created_at&.iso8601,
      updated_at: step.updated_at&.iso8601
    }
  end

  def step_summary(step)
    {
      id: step.id,
      name: step.name,
      color: step.color
    }
  end

  def tasks(task_list)
    records = task_list.to_a
    previews = Kanban::CardPreview.preview_map(records.flat_map(&:conversations))
    records.map { |task| task_payload(task, previews) }
  end

  def task(task)
    task_payload(task, Kanban::CardPreview.preview_map(task.conversations))
  end

  def task_payload(task, previews)
    conversation = task.conversations.first
    task_fields(task).merge(
      contact_name: conversation&.contact&.name.presence || task.title,
      preview: Kanban::CardPreview.conversation_preview(conversation, previews, task),
      channel: Kanban::CardPreview.channel_label(conversation&.inbox),
      board: task_board(task.board),
      board_step: task_step(task.board_step)
    )
  end

  def task_fields(task)
    {
      id: task.id,
      board_id: task.board_id,
      board_step_id: task.board_step_id,
      title: task.title,
      description: task.description,
      priority: task.priority,
      status: task.status,
      value: task.value&.to_f,
      start_date: task.start_date&.iso8601,
      due_date: task.due_date&.iso8601,
      custom_attributes: task.custom_attributes.presence || {},
      labels: Array(task.labels),
      assigned_agent_ids: Array(task.assigned_agent_ids),
      conversation_ids: task.conversation_display_ids,
      position: task.position,
      created_at: task.created_at&.iso8601,
      updated_at: task.updated_at&.iso8601
    }
  end

  def task_board(board)
    {
      id: board.id,
      name: board.name,
      steps: board.steps.sort_by(&:position).map { |step| step_summary(step) }
    }
  end

  def task_step(step)
    {
      id: step.id,
      name: step.name,
      description: step.description,
      cancelled: step.cancelled
    }
  end
end
