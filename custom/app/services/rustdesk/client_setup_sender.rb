class Rustdesk::ClientSetupSender
  Result = Struct.new(:error, keyword_init: true) do
    def success?
      error.nil?
    end
  end

  def initialize(account:, conversation:, user:)
    @account = account
    @conversation = conversation
    @user = user
  end

  def perform
    setting = Rustdesk::Setting.find_by(account_id: @account.id)
    return failure('not_configured') unless setting&.configured?

    setup_url = Rustdesk::ClientSetupUrl.for(@account)
    return failure('missing_frontend_url') if setup_url.blank?

    content = I18n.t(
      'rustdesk.client_setup_message',
      windows_url: Rustdesk::ClientSetupUrl.script(@account, 'windows.ps1'),
      linux_url: Rustdesk::ClientSetupUrl.script(@account, 'linux.sh'),
      macos_url: Rustdesk::ClientSetupUrl.script(@account, 'macos.sh')
    )
    Messages::MessageBuilder.new(@user, @conversation, { content: content, private: false, message_type: 'outgoing' }).perform
    Result.new
  end

  private

  def failure(code)
    Result.new(error: code)
  end
end
