# prepend_mod_with uses const_defined?(name, false), which does not autoload.
# Re-apply the Kanban prepends after reload so Conversation, Account, the
# presenter, and ActionCableListener keep the custom modules.
Rails.application.config.to_prepare do
  next unless ChatwootApp.custom?

  {
    Account => Custom::Account,
    Conversation => Custom::Conversation,
    Conversations::EventDataPresenter => Custom::Conversations::EventDataPresenter,
    ActionCableListener => Custom::ActionCableListener
  }.each do |klass, mod|
    klass.prepend(mod) unless klass.ancestors.include?(mod)
  end
end
