class LeafWhatsappCallingInbox < ApplicationRecord
  self.table_name = 'leaf_whatsapp_calling_inboxes'

  belongs_to :account
  belongs_to :inbox

  validates :inbox_id, uniqueness: true
  validate :inbox_belongs_to_account
  validate :whatsapp_cloud_inbox

  def self.enabled_for?(inbox)
    return false if inbox.blank?

    setting = LeafWhatsappCallingSetting.find_by(account_id: inbox.account_id)
    return false unless setting&.configured?

    find_by(inbox_id: inbox.id, enabled: true).present?
  end

  private

  def inbox_belongs_to_account
    return if inbox.blank? || account_id.blank?
    return if inbox.account_id == account_id

    errors.add(:inbox_id, 'must belong to the account')
  end

  def whatsapp_cloud_inbox
    return if inbox.blank?
    return if inbox.channel.is_a?(Channel::Whatsapp) && inbox.channel.provider == 'whatsapp_cloud'

    errors.add(:inbox_id, 'must be a WhatsApp Cloud inbox')
  end
end
