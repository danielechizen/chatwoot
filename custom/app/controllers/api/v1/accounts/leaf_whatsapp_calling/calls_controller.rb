class Api::V1::Accounts::LeafWhatsappCalling::CallsController < Api::V1::Accounts::BaseController
  before_action :set_call, except: [:index, :create, :inbox_status]

  def index
    calls = visible_calls
    calls = calls.open_calls unless history_request?
    calls = calls.where(conversation_id: params[:conversation_id]) if params[:conversation_id].present?
    calls = calls.includes(:contact, :inbox, :agent, :conversation).order(created_at: :desc)
    calls = calls.limit(50) if history_request?
    render json: calls.map { |call| Leaf::WhatsappCalling::Payload.call(call) }
  end

  def inbox_status
    inbox = Current.account.inboxes.find(params[:inbox_id])
    render json: { enabled: LeafWhatsappCallingInbox.enabled_for?(inbox) }
  end

  def create
    conversation = Current.account.conversations.find(params[:conversation_id])
    payload = service.start_outbound(conversation, Current.user)
    render json: payload
  rescue Leaf::WhatsappCalling::SessionService::Error => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def accept
    render json: service.accept(@call, Current.user)
  rescue Leaf::WhatsappCalling::SessionService::Error => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def reject
    service.reject(@call, Current.user)
    render json: Leaf::WhatsappCalling::Payload.call(@call.reload)
  rescue Leaf::WhatsappCalling::SessionService::Error => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def hangup
    service.hangup(@call, Current.user)
    render json: Leaf::WhatsappCalling::Payload.call(@call.reload)
  rescue Leaf::WhatsappCalling::SessionService::Error => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def transfer
    target = Current.account.users.find(params[:agent_id])
    render json: service.transfer(@call, Current.user, target)
  rescue Leaf::WhatsappCalling::SessionService::Error => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def accept_transfer
    render json: service.accept_transfer(@call, Current.user)
  rescue Leaf::WhatsappCalling::SessionService::Error => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def supervise
    render json: service.supervise(@call, Current.user, params[:mode].to_s)
  rescue Leaf::WhatsappCalling::SessionService::Error => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def token
    render json: service.agent_token(@call, Current.user)
  rescue Leaf::WhatsappCalling::SessionService::Error => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  private

  def set_call
    @call = LeafWhatsappCall.find_by!(id: params[:id], account_id: Current.account.id)
  end

  def visible_calls
    calls = LeafWhatsappCall.where(account_id: Current.account.id)
    return calls if Current.account_user.administrator?

    calls.where(inbox_id: Current.user.inboxes.where(account_id: Current.account.id).select(:id))
  end

  def history_request?
    ActiveModel::Type::Boolean.new.cast(params[:history])
  end

  def service
    @service ||= Leaf::WhatsappCalling::SessionService.new(Current.account)
  end
end
