class Rustdesk::SessionCreator
  REMOTE_ID_FORMAT = /\A[0-9A-Za-z_-]{3,64}\z/

  Result = Struct.new(:session, :connect_url, :open_mode, :error, keyword_init: true) do
    def success?
      error.nil?
    end
  end

  def initialize(account:, conversation:, user:, remote_id:, password:)
    @account = account
    @conversation = conversation
    @user = user
    @remote_id = remote_id.to_s.strip
    @password = password.to_s
  end

  def perform
    setting = Rustdesk::Setting.find_by(account_id: @account.id)
    return failure('not_configured') unless setting&.configured?
    return failure('invalid_remote_id') unless @remote_id.match?(REMOTE_ID_FORMAT)
    return failure('invalid_password') if @password.blank? || @password.length > 128

    setup_url = Rustdesk::ClientSetupUrl.for(@account)
    return failure('missing_frontend_url') if setup_url.blank?

    session = nil
    ActiveRecord::Base.transaction do
      session = create_session(setting)
      write_subscriber_message(session, setup_url)
      write_private_note(session)
    end
    connect_url = Rustdesk::ConnectUrl.new(setting, session.remote_id, @password).to_s
    Result.new(session: session, connect_url: connect_url, open_mode: setting.open_mode)
  end

  private

  def create_session(setting)
    Rustdesk::Session.create!(
      account: @account,
      conversation: @conversation,
      user: @user,
      remote_id: @remote_id,
      expires_at: setting.session_expiry_minutes.minutes.from_now
    )
  end

  def write_subscriber_message(session, setup_url)
    content = I18n.t(
      'rustdesk.subscriber_message',
      setup_url: setup_url,
      expires_at: formatted_expiry(session)
    )
    Messages::MessageBuilder.new(@user, @conversation, { content: content, private: false, message_type: 'outgoing' }).perform
  end

  def write_private_note(session)
    content = I18n.t(
      'rustdesk.private_note',
      remote_id: session.remote_id,
      password: @password,
      expires_at: formatted_expiry(session)
    )
    Messages::MessageBuilder.new(@user, @conversation, { content: content, private: true }).perform
  end

  def formatted_expiry(session)
    session.expires_at.in_time_zone.strftime(I18n.t('rustdesk.expiry_format'))
  end

  def failure(code)
    Result.new(error: code)
  end
end
