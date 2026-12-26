class Api::V1::Accounts::Kanban::BaseController < Api::V1::Accounts::BaseController
  rescue_from ActiveRecord::RecordInvalid, with: :render_record_invalid
  rescue_from Kanban::TaskMover::Error, Kanban::ConversationLinker::Error, Kanban::BoardBinder::Error, with: :render_kanban_error

  private

  def render_record_invalid(error)
    render json: { error: error.record.errors.full_messages.to_sentence }, status: :unprocessable_entity
  end

  def render_kanban_error(error)
    render json: { error: error.message }, status: :unprocessable_entity
  end

  def enveloped_params(root, permitted)
    source = params[root].present? ? params.require(root) : params
    source.permit(*permitted)
  end
end
