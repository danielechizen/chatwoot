class Api::V1::Accounts::Rustdesk::SettingsController < Api::V1::Accounts::BaseController
  before_action :check_admin_authorization?, only: [:update]

  def show
    render json: settings_payload
  end

  def update
    setting = Rustdesk::Setting.find_or_initialize_by(account_id: Current.account.id)
    setting.assign_attributes(setting_attributes)

    if setting.save
      render json: settings_payload
    else
      render json: { error: 'invalid_settings', details: setting.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def settings_payload
    setting = Rustdesk::Setting.find_by(account_id: Current.account.id)
    payload = {
      configured: setting&.configured? || false,
      open_mode: setting&.open_mode || Rustdesk::Setting::DEFAULT_OPEN_MODE
    }
    return payload unless Current.account_user.administrator?

    payload.merge(
      hbbs_host: setting&.hbbs_host.to_s,
      public_key: setting&.public_key.to_s,
      session_expiry_minutes: setting&.session_expiry_minutes || Rustdesk::Setting::DEFAULT_EXPIRY_MINUTES,
      client_setup_url: setting&.configured? ? Rustdesk::ClientSetupUrl.for(Current.account).to_s : ''
    )
  end

  def setting_attributes
    permitted = params.permit(:hbbs_host, :public_key, :session_expiry_minutes, :open_mode)
    {
      hbbs_host: permitted[:hbbs_host].to_s.strip,
      public_key: permitted[:public_key].to_s.strip,
      session_expiry_minutes: permitted[:session_expiry_minutes],
      open_mode: permitted[:open_mode].presence || Rustdesk::Setting::DEFAULT_OPEN_MODE
    }
  end
end
