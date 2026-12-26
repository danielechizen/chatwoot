class Rustdesk::ClientSetupUrl
  def self.for(account)
    base = ENV.fetch('FRONTEND_URL', '').to_s.strip.delete_suffix('/')
    return if base.blank?

    token = Rustdesk::ClientSetupToken.generate(account.id)
    "#{base}/rustdesk/setup/#{token}"
  end
end
