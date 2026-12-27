module Custom::Whatsapp::WebhookSetupService
  def subscribed_fields
    fields = super
    return fields if fields.include?('calls')
    return fields unless leaf_calling_subscribed?

    fields + ['calls']
  end

  private

  def leaf_calling_subscribed?
    inbox = @channel.inbox
    return false if inbox.blank?

    LeafWhatsappCallingInbox.enabled_for?(inbox)
  end
end
