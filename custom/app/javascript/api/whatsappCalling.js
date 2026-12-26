/* global axios */
import ApiClient from 'dashboard/api/ApiClient';

class WhatsappCallingAPI extends ApiClient {
  constructor() {
    super('leaf_whatsapp_calling', { accountScoped: true });
  }

  getSettings() {
    return axios.get(`${this.url}/settings`);
  }

  updateSettings(payload) {
    return axios.patch(`${this.url}/settings`, payload);
  }

  inboxStatus(inboxId) {
    return axios.get(`${this.url}/inbox_status`, {
      params: { inbox_id: inboxId },
    });
  }

  listCalls(conversationId) {
    return axios.get(`${this.url}/calls`, {
      params: conversationId ? { conversation_id: conversationId } : {},
    });
  }

  listCallHistory(params = {}) {
    return axios.get(`${this.url}/calls`, {
      params: { history: true, ...params },
    });
  }

  startCall(conversationId) {
    return axios.post(`${this.url}/calls`, { conversation_id: conversationId });
  }

  accept(callId) {
    return axios.post(`${this.url}/calls/${callId}/accept`);
  }

  reject(callId) {
    return axios.post(`${this.url}/calls/${callId}/reject`);
  }

  hangup(callId) {
    return axios.post(`${this.url}/calls/${callId}/hangup`);
  }

  transfer(callId, agentId) {
    return axios.post(`${this.url}/calls/${callId}/transfer`, {
      agent_id: agentId,
    });
  }

  acceptTransfer(callId) {
    return axios.post(`${this.url}/calls/${callId}/accept_transfer`);
  }

  supervise(callId, mode) {
    return axios.post(`${this.url}/calls/${callId}/supervise`, { mode });
  }

  inboxMembers(inboxId) {
    return axios.get(`${this.baseUrl()}/inbox_members/${inboxId}`);
  }
}

export default new WhatsappCallingAPI();
