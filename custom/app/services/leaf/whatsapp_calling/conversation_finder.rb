class Leaf::WhatsappCalling::ConversationFinder
  def initialize(inbox:, wa_id:, name: nil)
    @inbox = inbox
    @wa_id = wa_id.to_s.delete_prefix('+')
    @name = name
  end

  def perform
    contact_inbox = ContactInboxWithContactBuilder.new(
      inbox: @inbox,
      source_id: @wa_id,
      contact_attributes: contact_attributes
    ).perform

    conversation = contact_inbox.conversations.where.not(status: :resolved).order(last_activity_at: :desc).first
    conversation || create_conversation(contact_inbox)
  end

  private

  def contact_attributes
    phone = @wa_id.start_with?('+') ? @wa_id : "+#{@wa_id}"
    { name: @name.presence || phone, phone_number: phone }
  end

  def create_conversation(contact_inbox)
    Conversation.create!(
      account_id: @inbox.account_id,
      inbox_id: @inbox.id,
      contact_id: contact_inbox.contact_id,
      contact_inbox_id: contact_inbox.id
    )
  end
end
