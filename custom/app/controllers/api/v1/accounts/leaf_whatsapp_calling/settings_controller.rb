class Api::V1::Accounts::LeafWhatsappCalling::SettingsController < Api::V1::Accounts::BaseController
  before_action :check_admin_authorization?, only: [:update]

  def show
    render json: settings_payload
  end

  def update
    setting = LeafWhatsappCallingSetting.find_or_initialize_by(account_id: Current.account.id)
    setting.assign_attributes(setting_attributes)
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

    payload.merge(
      livekit_url: setting&.livekit_url.to_s,
      livekit_api_key: setting&.livekit_api_key.to_s,
      connector_url: setting&.connector_url.to_s,
      recording_directory: setting&.recording_directory.to_s,
      livekit_api_secret_configured: setting&.livekit_api_secret.present?,
      connector_token_configured: setting&.connector_token.present?,
      inboxes: inbox_payload
    )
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

  def setting_attributes
    permitted = params.permit(
      :enabled, :livekit_url, :livekit_api_key, :livekit_api_secret,
      :connector_url, :connector_token, :recording_directory
    )
    attributes = {
      enabled: ActiveModel::Type::Boolean.new.cast(permitted[:enabled]),
      livekit_url: permitted[:livekit_url].to_s.strip,
      livekit_api_key: permitted[:livekit_api_key].to_s.strip,
      connector_url: permitted[:connector_url].to_s.strip,
      recording_directory: permitted[:recording_directory].to_s.strip
    }
    attributes[:livekit_api_secret] = permitted[:livekit_api_secret] if permitted[:livekit_api_secret].present?
    attributes[:connector_token] = permitted[:connector_token] if permitted[:connector_token].present?
    attributes
  end

  def whatsapp_cloud?(inbox)
    inbox.channel.is_a?(Channel::Whatsapp) && inbox.channel.provider == 'whatsapp_cloud'
  end
end
