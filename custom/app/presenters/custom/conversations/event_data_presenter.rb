module Custom::Conversations::EventDataPresenter
  def push_data
    super.merge(kanban_task: __getobj__.kanban_task_payload)
  end
end
