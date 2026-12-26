const STATUS_MAP = {
  ringing: 'ringing',
  connecting: 'in-progress',
  in_progress: 'in-progress',
  transferring: 'in-progress',
  completed: 'completed',
  failed: 'failed',
};

const toUnixTimestamp = value => {
  if (!value) return 0;
  if (typeof value === 'number') return value;
  return Math.floor(new Date(value).getTime() / 1000);
};

const mappedStatus = call => {
  if (call.status === 'rejected') return 'no-answer';
  return STATUS_MAP[call.status] || 'failed';
};

const mappedContact = call => {
  if (!call.contact) return null;
  return {
    id: call.contact.id,
    name: call.contact.name,
    phoneNumber: call.contact.phone_number,
    avatar: call.contact.avatar,
  };
};

const mappedAgent = call => {
  if (!call.agent) return null;
  return {
    id: call.agent.id,
    name: call.agent.name,
    avatar: call.agent.avatar,
  };
};

const mappedInbox = call => ({
  id: call.inbox?.id || call.inbox_id,
  name: call.inbox?.name || call.inbox_name || '',
  channelType: call.inbox?.channel_type,
  medium: call.inbox?.medium,
});

const mappedConversation = call => ({
  id: call.conversation?.id || call.conversation_id,
  displayId: call.conversation?.display_id || call.conversation_display_id,
});

export const mapLeafCallListItem = call => ({
  id: call.id,
  status: mappedStatus(call),
  direction: call.direction === 'outgoing' ? 'outbound' : 'inbound',
  createdAt: toUnixTimestamp(call.created_at),
  durationSeconds: call.duration_seconds || 0,
  recordingUrl: call.recording_url || null,
  messageId: null,
  contact: mappedContact(call),
  agent: mappedAgent(call),
  inbox: mappedInbox(call),
  conversation: mappedConversation(call),
});
