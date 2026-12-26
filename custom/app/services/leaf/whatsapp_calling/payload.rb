module Leaf::WhatsappCalling::Payload
  module_function

  def call(record)
    {
      id: record.id,
      account_id: record.account_id,
      inbox_id: record.inbox_id,
      conversation_id: record.conversation_id,
      contact_id: record.contact_id,
      contact_name: record.contact&.name,
      agent_id: record.agent_id,
      transfer_to_agent_id: record.transfer_to_agent_id,
      provider_call_id: record.provider_call_id,
      direction: record.direction,
      status: record.status,
      room_name: record.room_name,
      started_at: record.started_at,
      ended_at: record.ended_at
    }
  end
end
