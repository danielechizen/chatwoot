class Leaf::WhatsappCalling::SessionService
  class Error < StandardError; end

  def initialize(account)
    @account = account
    @setting = LeafWhatsappCallingSetting.find_by(account_id: account.id)
  end

  def handle_webhook(inbox, params)
    Leaf::WhatsappCalling::WebhookHandler.new(@account, @setting).perform(inbox, params)
  end

  def accept(call, agent)
    ensure_open_member!(call, agent)
    ensure_transfer_owner!(call, agent)
    return token_payload(call, agent, can_publish: true, hidden: false) if call.in_progress? && call.agent_id == agent.id

    accept_on_meta!(call) if call.incoming? && call.status == 'ringing'
    connect_media!(call) if call.incoming?
    mark_answered!(call, agent)
    Leaf::WhatsappCalling::Recorder.new(@setting).start(call)
    connector.announce(call.provider_call_id)
    Leaf::WhatsappCalling::Broadcaster.call_updated(call)
    token_payload(call, agent, can_publish: true, hidden: false)
  end

  def reject(call, agent)
    raise Error, 'not_inbox_member' unless inbox_member?(call.inbox, agent)

    graph_for(call).reject(call.provider_call_id)
    connector.hangup(call.provider_call_id)
    Leaf::WhatsappCalling::CallFinisher.new(@setting).finish(call, 'rejected')
  end

  def hangup(call, agent)
    raise Error, 'not_allowed' unless inbox_member?(call.inbox, agent) || administrator?(agent)

    graph_for(call).terminate(call.provider_call_id)
    connector.hangup(call.provider_call_id)
    Leaf::WhatsappCalling::CallFinisher.new(@setting).finish(call, 'completed')
  end

  def start_outbound(conversation, agent)
    call = Leaf::WhatsappCalling::OutboundStarter.new(@account, @setting).perform(conversation, agent)
    token_payload(call, agent, can_publish: true, hidden: false)
  end

  def transfer(call, from_agent, to_agent)
    raise Error, 'call_not_active' unless call.in_progress?
    raise Error, 'not_current_agent' unless call.agent_id == from_agent.id
    raise Error, 'not_inbox_member' unless inbox_member?(call.inbox, to_agent)
    raise Error, 'same_agent' if from_agent.id == to_agent.id

    call.update!(status: 'transferring', transfer_to_agent_id: to_agent.id)
    Leaf::WhatsappCalling::Broadcaster.call_updated(call)
    Leaf::WhatsappCalling::Payload.call(call)
  end

  def accept_transfer(call, agent)
    raise Error, 'transfer_not_pending' unless call.status == 'transferring' && call.transfer_to_agent_id == agent.id

    previous_agent_id = call.agent_id
    call.update!(status: 'in_progress', agent_id: agent.id, transfer_to_agent_id: nil)
    call.conversation.update!(assignee_id: agent.id)
    Leaf::WhatsappCalling::Broadcaster.call_updated(call)
    token_payload(call, agent, can_publish: true, hidden: false).merge(previous_agent_id: previous_agent_id)
  end

  def supervise(call, admin, mode)
    raise Error, 'not_administrator' unless administrator?(admin)
    raise Error, 'call_not_active' unless call.in_progress? || call.status == 'transferring'
    raise Error, 'unknown_mode' unless %w[listen join].include?(mode)

    token_payload(call, admin, can_publish: mode == 'join', hidden: mode == 'listen')
  end

  def agent_token(call, agent)
    raise Error, 'not_allowed' unless call.agent_id == agent.id || administrator?(agent)

    token_payload(call, agent, can_publish: true, hidden: false)
  end

  private

  def ensure_open_member!(call, agent)
    raise Error, 'call_not_open' unless call.open?
    raise Error, 'not_inbox_member' unless inbox_member?(call.inbox, agent)
  end

  def ensure_transfer_owner!(call, agent)
    return unless call.status == 'transferring'
    return if call.transfer_to_agent_id == agent.id

    raise Error, 'transfer_pending'
  end

  def accept_on_meta!(call)
    answer = connector_answer(call)
    raise Error, 'connector_failed' if answer.blank?
    raise Error, 'meta_accept_failed' unless graph_for(call).accept(call.provider_call_id, answer)
  end

  def connect_media!(call)
    raise Error, 'connector_failed' if connector.connect_media(call.provider_call_id).blank?
  end

  def mark_answered!(call, agent)
    call.update!(
      status: 'in_progress',
      agent_id: agent.id,
      transfer_to_agent_id: nil,
      started_at: call.started_at || Time.current
    )
    call.conversation.update!(assignee_id: agent.id) if call.conversation.assignee_id != agent.id
  end

  def connector_answer(call)
    prepared = connector.prepare_inbound(
      call_id: call.provider_call_id,
      room_name: call.room_name,
      sdp_offer: nil
    )
    prepared && prepared['sdp_answer']
  end

  def token_payload(call, user, can_publish:, hidden:)
    identity = "user-#{user.id}-#{SecureRandom.hex(4)}"
    token = livekit.participant_token(
      room_name: call.room_name,
      identity: identity,
      name: user.name,
      can_publish: can_publish,
      hidden: hidden
    )
    {
      call: Leaf::WhatsappCalling::Payload.call(call),
      livekit_url: @setting.livekit_url,
      token: token,
      can_publish: can_publish,
      hidden: hidden
    }
  end

  def inbox_member?(inbox, user)
    inbox.members.exists?(id: user.id) || administrator?(user)
  end

  def administrator?(user)
    @account.account_users.find_by(user_id: user.id)&.administrator?
  end

  def graph_for(call)
    Leaf::WhatsappCalling::GraphClient.new(call.inbox.channel)
  end

  def connector
    @connector ||= Leaf::WhatsappCalling::ConnectorClient.new(@setting)
  end

  def livekit
    @livekit ||= Leaf::WhatsappCalling::LivekitClient.new(@setting)
  end
end
