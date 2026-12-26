class Api::V1::Accounts::LeafWhatsappCalling::CallsController < Api::V1::Accounts::BaseController
  before_action :set_call, except: [:index, :create, :inbox_status]

  def index
    calls = visible_calls
    calls = calls.open_calls unless history_request?
    calls = calls.where(conversation_id: params[:conversation_id]) if params[:conversation_id].present?
    calls = filtered_history(calls) if history_request?
    calls = calls.includes(:contact, :agent, :conversation, inbox: :channel).order(created_at: :desc)
    return render_history(calls) if history_request?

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

  def filtered_history(calls)
    calls = calls.where(agent_id: params[:agent_id]) if params[:agent_id].present?
    calls = calls.where(inbox_id: params[:inbox_id]) if params[:inbox_id].present?
    apply_activity_filter(calls)
  end

  def apply_activity_filter(calls)
    case params[:activity].to_s
    when 'missed'
      calls.where(direction: 'incoming', status: %w[rejected failed])
    when 'no_reply'
      calls.where(direction: 'outgoing', status: %w[rejected failed])
    when 'incoming'
      calls.where(direction: 'incoming')
    when 'outgoing'
      calls.where(direction: 'outgoing')
    when 'in_progress'
      calls.open_calls
    else
      calls
    end
  end

  def render_history(calls)
    page = [params[:page].to_i, 1].max
    per_page = 25
    total = calls.count
    records = calls.offset((page - 1) * per_page).limit(per_page)
    render json: {
      payload: records.map { |call| Leaf::WhatsappCalling::Payload.call(call) },
      meta: { count: total, current_page: page }
    }
  end

  def service
    @service ||= Leaf::WhatsappCalling::SessionService.new(Current.account)
  end
end
