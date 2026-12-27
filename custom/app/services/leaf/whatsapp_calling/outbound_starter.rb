class Leaf::WhatsappCalling::OutboundStarter
  def initialize(account, setting)
    @account = account
    @setting = setting
  end

  def perform(conversation, agent)
    inbox = conversation.inbox
    ensure_allowed!(inbox, agent)
    wa_id = conversation.contact.phone_number.to_s.delete_prefix('+')
    raise Leaf::WhatsappCalling::SessionService::Error, 'missing_phone' if wa_id.blank?

    ensure_permission!(inbox, wa_id)
    room_name = "leaf-call-#{SecureRandom.uuid}"
    call_id = connect_media(inbox, wa_id, room_name)
    call = create_call(conversation, agent, call_id, room_name)
    Leaf::WhatsappCalling::Broadcaster.call_updated(call)
    call
  end

  private

  def ensure_allowed!(inbox, agent)
    raise Leaf::WhatsappCalling::SessionService::Error, 'calling_disabled' unless LeafWhatsappCallingInbox.enabled_for?(inbox)
    raise Leaf::WhatsappCalling::SessionService::Error, 'not_inbox_member' unless inbox_member?(inbox, agent)
  end

  def ensure_permission!(inbox, wa_id)
    permission = graph_for_inbox(inbox).call_permission(wa_id)
    raise Leaf::WhatsappCalling::SessionService::Error, 'permission_check_failed' if permission.blank?
    return if start_call_allowed?(permission)

    raise Leaf::WhatsappCalling::SessionService::Error, 'permission_pending' unless permission_request_allowed?(permission)

    sent = graph_for_inbox(inbox).send_permission_request(
      wa_id,
      I18n.with_locale(inbox.account.locale) { I18n.t('leaf_whatsapp_calling.permission_request') }
    )
    raise Leaf::WhatsappCalling::SessionService::Error, 'permission_request_failed' if sent.blank?

    raise Leaf::WhatsappCalling::SessionService::Error, 'permission_required'
  end

  def connect_media(inbox, wa_id, room_name)
    offer = connector.prepare_outbound(room_name: room_name)
    raise Leaf::WhatsappCalling::SessionService::Error, 'connector_failed' unless valid_offer?(offer)

    response = graph_for_inbox(inbox).initiate(wa_id, offer['sdp_offer'])
    call_id = meta_call_id(response)
    raise Leaf::WhatsappCalling::SessionService::Error, 'meta_connect_failed' if call_id.blank?

    bound = connector.bind_call(offer['session_id'], call_id)
    raise Leaf::WhatsappCalling::SessionService::Error, 'connector_failed' if bound.blank?

    call_id
  end

  def valid_offer?(offer)
    offer.present? && offer['sdp_offer'].present? && offer['session_id'].present?
  end

  def meta_call_id(response)
    return unless response.is_a?(Hash)

    response.dig('calls', 0, 'id') || response['call_id'] || response['id']
  end

  def create_call(conversation, agent, call_id, room_name)
    LeafWhatsappCall.create!(
      account: @account,
      inbox: conversation.inbox,
      conversation: conversation,
      contact: conversation.contact,
      agent: agent,
      provider_call_id: call_id,
      direction: 'outgoing',
      status: 'connecting',
      room_name: room_name
    )
  end

  def start_call_allowed?(permission)
    action_allowed?(permission, 'start_call')
  end

  def permission_request_allowed?(permission)
    action_allowed?(permission, 'send_call_permission_request')
  end

  def action_allowed?(permission, name)
    actions = Array(permission['actions'] || permission[:actions])
    action = actions.find { |item| action_name(item) == name }
    action.present? && can_perform?(action)
  end

  def action_name(action)
    action['action_name'] || action[:action_name]
  end

  def can_perform?(action)
    action['can_perform_action'] || action[:can_perform_action]
  end

  def inbox_member?(inbox, user)
    inbox.members.exists?(id: user.id) || administrator?(user)
  end

  def administrator?(user)
    @account.account_users.find_by(user_id: user.id)&.administrator?
  end

  def graph_for_inbox(inbox)
    Leaf::WhatsappCalling::GraphClient.new(inbox.channel)
  end

  def connector
    @connector ||= Leaf::WhatsappCalling::ConnectorClient.new(@setting)
  end
end
