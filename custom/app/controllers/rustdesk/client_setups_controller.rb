class Rustdesk::ClientSetupsController < PublicController
  PLATFORMS = {
    'windows.ps1' => :windows,
    'linux.sh' => :linux,
    'macos.sh' => :macos
  }.freeze

  def show
    return unless load_setup

    I18n.with_locale(setup_locale) { render :show, layout: false }
  end

  def script
    return unless load_setup

    platform = PLATFORMS[params[:platform]]
    return head :not_found if platform.nil?

    body = Rustdesk::ClientSetupScripts.new(@setting).public_send(platform)
    send_data body, filename: "rustdesk-#{params[:platform]}", type: 'text/plain', disposition: 'inline'
  end

  private

  def load_setup
    account_id = Rustdesk::ClientSetupToken.account_id(params[:token])
    @setting = Rustdesk::Setting.find_by(account_id: account_id) if account_id
    return true if @setting&.configured?

    render plain: I18n.t('rustdesk.setup_page.missing'), status: :not_found
    false
  end

  def setup_locale
    @setting.account.locale
  end
end
