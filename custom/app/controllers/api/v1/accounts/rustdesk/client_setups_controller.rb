class Api::V1::Accounts::Rustdesk::ClientSetupsController < Api::V1::Accounts::BaseController
  def create
    conversation = conversation_from_params
    return if performed?

    result = Rustdesk::ClientSetupSender.new(
      account: Current.account,
      conversation: conversation,
      user: Current.user
    ).perform

    if result.success?
      render json: { setup_url: Rustdesk::ClientSetupUrl.for(Current.account) }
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
end
