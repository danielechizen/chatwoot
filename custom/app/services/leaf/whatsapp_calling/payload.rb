module Leaf::WhatsappCalling::Payload
  module_function

  def call(record)
    identity_payload(record).merge(call_payload(record))
  end

  def identity_payload(record)
    {
      id: record.id,
      account_id: record.account_id,
      inbox_id: record.inbox_id,
      conversation_id: record.conversation_id,
      conversation_display_id: record.conversation&.display_id,
      contact_id: record.contact_id,
      contact_name: record.contact&.name,
      inbox_name: record.inbox&.name,
      agent_id: record.agent_id,
      agent_name: record.agent&.name,
      transfer_to_agent_id: record.transfer_to_agent_id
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
      created_at: record.created_at
    }
  end
end
