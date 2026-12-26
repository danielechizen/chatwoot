class Rustdesk::ClientSetupToken
  PURPOSE = 'rustdesk_client_setup'.freeze

  def self.generate(account_id)
    verifier.generate(account_id)
  end

  def self.account_id(token)
    verifier.verify(token.to_s)
  rescue ActiveSupport::MessageVerifier::InvalidSignature
    nil
  end

  def self.verifier
    Rails.application.message_verifier(PURPOSE)
  end
  private_class_method :verifier
end
