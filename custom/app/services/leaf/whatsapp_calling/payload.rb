module Leaf::WhatsappCalling::Payload
  module_function

  def call(record)
    identity_payload(record).merge(call_payload(record))
  end

  def identity_payload(record)
    identity_ids(record).merge(identity_names(record)).merge(nested_records(record))
  end

  def identity_ids(record)
    {
      id: record.id,
      account_id: record.account_id,
      inbox_id: record.inbox_id,
      conversation_id: record.conversation_id,
      contact_id: record.contact_id,
      agent_id: record.agent_id,
      transfer_to_agent_id: record.transfer_to_agent_id
    }
  end

  def identity_names(record)
    {
      conversation_display_id: record.conversation&.display_id,
      contact_name: record.contact&.name,
      inbox_name: record.inbox&.name,
      agent_name: record.agent&.available_name.presence || record.agent&.name
    }
  end

  def nested_records(record)
    {
      contact: contact_payload(record.contact),
      agent: agent_payload(record.agent),
      inbox: inbox_payload(record.inbox),
      conversation: conversation_payload(record.conversation)
    }
  end

  def call_payload(record)
    {
      provider_call_id: record.provider_call_id,
      direction: record.direction,
      status: record.status,
      room_name: record.room_name,
      started_at: record.started_at,
      ended_at: record.ended_at,
      created_at: record.created_at,
      duration_seconds: duration_seconds(record)
    }
  end

  def contact_payload(contact)
    return if contact.blank?

    {
      id: contact.id,
      name: contact.name,
      phone_number: contact.phone_number,
      avatar: contact.avatar_url
    }
  end

  def agent_payload(agent)
    return if agent.blank?

    {
      id: agent.id,
      name: agent.available_name.presence || agent.name,
      avatar: agent.avatar_url
    }
  end

  def inbox_payload(inbox)
    return if inbox.blank?

    {
      id: inbox.id,
      name: inbox.name,
      channel_type: inbox.channel_type,
      medium: inbox.channel.try(:medium)
    }
  end

  def conversation_payload(conversation)
    return if conversation.blank?

    {
      id: conversation.id,
      display_id: conversation.display_id
    }
  end

  def duration_seconds(record)
    return 0 if record.started_at.blank? || record.ended_at.blank?

    (record.ended_at - record.started_at).to_i
  end
end
