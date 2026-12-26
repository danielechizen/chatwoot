module Custom::Webhooks::WhatsappEventsJob
  def handle_message_events(channel, params, locked_sender_id = nil)
    if leaf_call_event?(params) && LeafWhatsappCallingInbox.enabled_for?(channel.inbox)
      Leaf::WhatsappCalling::SessionService.new(channel.account).handle_webhook(channel.inbox, params)
      return
    end

    super
  end

  private

  def leaf_call_event?(params)
    params.with_indifferent_access.dig(:entry, 0, :changes, 0, :field) == 'calls'
  end
end
