module Custom::ActionCableListener
  def kanban_task_updated(event)
    task = event.data[:task]
    return if task.blank?

    broadcast_kanban_event(task.account, 'kanban.task.updated', Kanban::Payload.task(task))
  end

  def kanban_task_deleted(event)
    task_data = event.data[:task_data]
    return if task_data.blank?

    account = Account.find_by(id: task_data[:account_id])
    return if account.blank?

    broadcast_kanban_event(account, 'kanban.task.deleted', task_data)
  end

  private

  def broadcast_kanban_event(account, event_name, payload)
    tokens = user_tokens(account, account.agents)
    broadcast(account, tokens, event_name, payload)
  end
end
