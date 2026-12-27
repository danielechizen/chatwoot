class Leaf::WhatsappCalling::WebhookHandler
  def initialize(account, setting)
    @account = account
    @setting = setting
  end

  def perform(inbox, params)
    return unless LeafWhatsappCallingInbox.enabled_for?(inbox)

    value = webhook_value(params)
    Array(value[:calls]).each { |payload| handle_call_event(inbox, payload.with_indifferent_access, value[:contacts]) }
    Array(value[:statuses]).each { |payload| handle_status(inbox, payload.with_indifferent_access) }
  end

  private

  def webhook_value(params)
    value = params.dig(:entry, 0, :changes, 0, :value) || params.dig('entry', 0, 'changes', 0, 'value') || {}
    value.with_indifferent_access
  end

  def handle_call_event(inbox, payload, contacts)
    case payload[:event]
    when 'connect' then handle_connect(inbox, payload, contacts)
    when 'terminate' then handle_terminate(payload)
    end
  end

  def handle_connect(inbox, payload, contacts)
    sdp_type = payload.dig(:session, :sdp_type).to_s.downcase
    create_inbound(inbox, payload, contacts) if sdp_type == 'offer'
    apply_outbound_answer(payload) if sdp_type == 'answer'
  end

  def create_inbound(inbox, payload, contacts)
    return if LeafWhatsappCall.exists?(provider_call_id: payload[:id])

    conversation = conversation_for(inbox, payload, contacts)
    room_name = "leaf-call-#{SecureRandom.uuid}"
    prepared = connector.prepare_inbound(
      call_id: payload[:id],
      room_name: room_name,
      sdp_offer: payload.dig(:session, :sdp)
    )
    return reject_unprepared(inbox, payload[:id]) if prepared.blank? || prepared['sdp_answer'].blank?

    graph_for_inbox(inbox).pre_accept(payload[:id], prepared['sdp_answer'])
    call = LeafWhatsappCall.create!(inbound_attributes(inbox, conversation, payload[:id], room_name))
    Leaf::WhatsappCalling::Broadcaster.call_updated(call)
  end

  def conversation_for(inbox, payload, contacts)
    contact_payload = (Array(contacts).first || {}).with_indifferent_access
    wa_id = payload[:from].presence || contact_payload[:wa_id]
    Leaf::WhatsappCalling::ConversationFinder.new(
      inbox: inbox,
      wa_id: wa_id,
      name: contact_payload.dig(:profile, :name)
    ).perform
  end

  def inbound_attributes(inbox, conversation, call_id, room_name)
    {
      account: inbox.account,
      inbox: inbox,
      conversation: conversation,
      contact: conversation.contact,
      provider_call_id: call_id,
      direction: 'incoming',
      status: 'ringing',
      room_name: room_name
    }
  end

  def reject_unprepared(inbox, call_id)
    graph_for_inbox(inbox).reject(call_id)
  end

  def apply_outbound_answer(payload)
    call = LeafWhatsappCall.find_by(provider_call_id: payload[:id])
    return if call.blank?

    connector.apply_answer(call.provider_call_id, payload.dig(:session, :sdp))
  end

  def handle_status(inbox, payload)
    return unless payload[:type] == 'call'

    call = LeafWhatsappCall.find_by(provider_call_id: payload[:id], inbox_id: inbox.id)
    return if call.blank? || payload[:status] != 'ACCEPTED' || !call.outgoing?

    call.update!(status: 'in_progress', started_at: Time.current)
    Leaf::WhatsappCalling::Recorder.new(@setting).start(call)
    connector.announce(call.provider_call_id)
    Leaf::WhatsappCalling::Broadcaster.call_updated(call)
  end

  def handle_terminate(payload)
    call = LeafWhatsappCall.find_by(provider_call_id: payload[:id])
    return if call.blank? || !call.open?

    connector.hangup(call.provider_call_id)
    Leaf::WhatsappCalling::CallFinisher.new(@setting).finish(call, terminate_status(call))
  end

  def terminate_status(call)
    return 'rejected' if call.started_at.blank?

    'completed'
  end

  def graph_for_inbox(inbox)
    Leaf::WhatsappCalling::GraphClient.new(inbox.channel)
  end

  def connector
    @connector ||= Leaf::WhatsappCalling::ConnectorClient.new(@setting)
  end
end
