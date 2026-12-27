Rails.application.config.to_prepare do
  next unless ChatwootApp.custom?

  {
    ActionCableListener => Custom::ActionCableListener,
    Whatsapp::WebhookSetupService => Custom::Whatsapp::WebhookSetupService,
    Webhooks::WhatsappEventsJob => Custom::Webhooks::WhatsappEventsJob
  }.each do |klass, mod|
    klass.prepend(mod) unless klass.ancestors.include?(mod)
  end
end
