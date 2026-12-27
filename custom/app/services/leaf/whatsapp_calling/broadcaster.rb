module Leaf::WhatsappCalling::Broadcaster
  module_function

  def call_updated(call)
    Rails.configuration.dispatcher.dispatch(
      'leaf.whatsapp_call.updated',
      Time.zone.now,
      call: call
    )
  end
end
