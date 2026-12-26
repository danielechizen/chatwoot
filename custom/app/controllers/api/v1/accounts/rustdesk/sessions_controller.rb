class Api::V1::Accounts::Rustdesk::SessionsController < Api::V1::Accounts::BaseController
  def show
    conversation = conversation_from_params
    return if performed?

    session = latest_session(conversation)
    return render json: { session: nil } if session.blank?

    render json: { session: session_payload(session) }
  end

  def create
    conversation = conversation_from_params
    return if performed?

    result = Rustdesk::SessionCreator.new(
      account: Current.account,
      conversation: conversation,
      user: Current.user,
      remote_id: params[:remote_id],
      password: params[:password]
    ).perform

    if result.success?
      render json: {
        session: session_payload(result.session).merge(
          connect_url: result.connect_url,
          open_mode: result.open_mode
        )
      }
    else
      render json: { error: result.error }, status: :unprocessable_entity
    end
  end

  private

  def conversation_from_params
    conversation_id = params[:conversation_id]
    unless conversation_id.is_a?(String) && conversation_id.match?(/\A[1-9]\d*\z/)
      render json: { error: 'invalid_conversation' }, status: :unprocessable_entity
      return
    end

    conversation = Current.account.conversations.find_by!(display_id: conversation_id)
    authorize conversation, :show?
    conversation
  end

  def latest_session(conversation)
    Rustdesk::Session.where(account_id: Current.account.id, conversation_id: conversation.id).order(created_at: :desc).first
  end

  def session_payload(session)
    {
      id: session.id,
      remote_id: session.remote_id,
      expires_at: session.expires_at.utc.iso8601,
      expired: session.expired?,
      conversation_id: session.conversation.display_id,
      user_id: session.user_id
    }
  end
end
