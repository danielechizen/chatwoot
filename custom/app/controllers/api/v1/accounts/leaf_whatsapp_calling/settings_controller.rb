class Api::V1::Accounts::LeafWhatsappCalling::SettingsController < Api::V1::Accounts::BaseController
  before_action :check_admin_authorization?, only: [:update]

  def show
    render json: settings_payload
  end

  def update
    setting = LeafWhatsappCallingSetting.find_or_initialize_by(account_id: Current.account.id)
    setting.enabled = ActiveModel::Type::Boolean.new.cast(params[:enabled])
    unless setting.save
      render json: { error: 'invalid_settings', details: setting.errors.full_messages }, status: :unprocessable_entity
      return
    end

    Leaf::WhatsappCalling::InboxFlagUpdater.new(Current.account, params[:inboxes]).perform
    render json: settings_payload
  end

  private

  def settings_payload
    setting = LeafWhatsappCallingSetting.find_by(account_id: Current.account.id)
    payload = {
      configured: setting&.configured? || false,
      enabled: setting&.enabled? || false
    }
    return payload unless Current.account_user.administrator?

    payload.merge(inboxes: inbox_payload)
  end

  def inbox_payload
    Current.account.inboxes.includes(:channel).select { |inbox| whatsapp_cloud?(inbox) }.map do |inbox|
      flag = LeafWhatsappCallingInbox.find_by(inbox_id: inbox.id)
      {
        id: inbox.id,
        name: inbox.name,
        enabled: flag&.enabled? || false,
        recording_enabled: flag.nil? || flag.recording_enabled?
      }
    end
  end

  def whatsapp_cloud?(inbox)
    inbox.channel.is_a?(Channel::Whatsapp) && inbox.channel.provider == 'whatsapp_cloud'
  end
end
