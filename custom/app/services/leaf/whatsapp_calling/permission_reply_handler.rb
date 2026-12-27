class Leaf::WhatsappCalling::PermissionReplyHandler
  def perform(inbox, params)
    return unless LeafWhatsappCallingInbox.enabled_for?(inbox)

    message = permission_message(params)
    return if message.blank? || message[:from].blank?

    reply = message.dig(:interactive, :call_permission_reply) || {}
    conversation = conversation_for(inbox, message)
    conversation.messages.create!(
      account_id: inbox.account_id,
      inbox_id: inbox.id,
      message_type: :activity,
      content: I18n.with_locale(inbox.account.locale) { reply_content(reply) }
    )
  end

  private

  def permission_message(params)
    value = params.dig(:entry, 0, :changes, 0, :value) || params.dig('entry', 0, 'changes', 0, 'value') || {}
    message = Array(value.with_indifferent_access[:messages]).first
    return if message.blank?

    message = message.with_indifferent_access
    return unless message.dig(:interactive, :type) == 'call_permission_reply'

    message
  end

  def conversation_for(inbox, message)
    Leaf::WhatsappCalling::ConversationFinder.new(
      inbox: inbox,
      wa_id: message[:from],
      name: message.dig(:profile, :name)
    ).perform
  end

  def reply_content(reply)
    if reply[:response].to_s == 'accept'
      I18n.t('leaf_whatsapp_calling.permission_accepted')
    else
      I18n.t('leaf_whatsapp_calling.permission_rejected')
    end
  end
end
