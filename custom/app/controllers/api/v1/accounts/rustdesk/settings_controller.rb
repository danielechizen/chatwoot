class Api::V1::Accounts::Rustdesk::SettingsController < Api::V1::Accounts::BaseController
  before_action :check_admin_authorization?, only: [:update]

  def show
    render json: settings_payload
  end

  def update
    setting = Rustdesk::Setting.find_or_initialize_by(account_id: Current.account.id)
    setting.assign_attributes(setting_attributes)

    if setting.save
      @current_setting = setting
      render json: settings_payload
    else
      render json: { error: 'invalid_settings', details: setting.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def settings_payload
    payload = {
      configured: remote_access_configured?,
      enabled: remote_access_enabled?,
      open_mode: remote_access_open_mode
    }
    return payload unless Current.account_user.administrator?

    payload.merge(admin_settings_payload)
  end

  def remote_access_configured?
    current_setting&.configured? || false
  end

  def remote_access_enabled?
    current_setting&.enabled? || false
  end

  def remote_access_open_mode
    current_setting&.open_mode || Rustdesk::Setting::DEFAULT_OPEN_MODE
  end

  def current_setting
    return @current_setting if defined?(@current_setting)

    @current_setting = Rustdesk::Setting.find_by(account_id: Current.account.id)
  end

  def admin_settings_payload
    {
      hbbs_host: current_setting&.hbbs_host.to_s,
      public_key: current_setting&.public_key.to_s,
      session_expiry_minutes: current_setting&.session_expiry_minutes || Rustdesk::Setting::DEFAULT_EXPIRY_MINUTES,
      client_setup_url: remote_access_configured? ? Rustdesk::ClientSetupUrl.for(Current.account).to_s : ''
    }
  end

  def setting_attributes
    permitted = params.permit(:hbbs_host, :public_key, :session_expiry_minutes, :open_mode, :enabled)
    attributes = {
      hbbs_host: permitted[:hbbs_host].to_s.strip,
      public_key: permitted[:public_key].to_s.strip,
      session_expiry_minutes: permitted[:session_expiry_minutes],
      open_mode: permitted[:open_mode].presence || Rustdesk::Setting::DEFAULT_OPEN_MODE
    }
    attributes[:enabled] = ActiveModel::Type::Boolean.new.cast(permitted[:enabled]) if params.key?(:enabled)
    attributes
  end
end
