class Leaf::WhatsappCalling::InboxFlagUpdater
  def initialize(account, inbox_params_list)
    @account = account
    @inbox_params_list = inbox_params_list
  end

  def perform
    Array(@inbox_params_list).each { |inbox_params| update_one(inbox_params) }
  end

  private

  def update_one(inbox_params)
    inbox = @account.inboxes.find_by(id: param(inbox_params, :id))
    return if inbox.blank? || !whatsapp_cloud?(inbox)

    flag = LeafWhatsappCallingInbox.find_or_initialize_by(inbox_id: inbox.id, account_id: @account.id)
    flag.enabled = ActiveModel::Type::Boolean.new.cast(param(inbox_params, :enabled))
    assign_recording(flag, inbox_params)
    flag.save!
    enable_meta_calling(inbox) if flag.enabled?
  end

  def assign_recording(flag, inbox_params)
    if inbox_params.key?(:recording_enabled) || inbox_params.key?('recording_enabled')
      flag.recording_enabled = ActiveModel::Type::Boolean.new.cast(param(inbox_params, :recording_enabled))
    end
    flag.recording_enabled = true if flag.recording_enabled.nil?
  end

  def enable_meta_calling(inbox)
    channel = inbox.channel
    Leaf::WhatsappCalling::GraphClient.new(channel).enable_calling!
    Whatsapp::WebhookSetupService.new(channel).register_callback
  rescue StandardError => e
    Rails.logger.error("[LEAF CALL] Meta calling setup failed for inbox #{inbox.id}: #{e.message}")
  end

  def whatsapp_cloud?(inbox)
    inbox.channel.is_a?(Channel::Whatsapp) && inbox.channel.provider == 'whatsapp_cloud'
  end

  def param(inbox_params, key)
    inbox_params[key] || inbox_params[key.to_s]
  end
end
