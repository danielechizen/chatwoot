/* global axios */
import ApiClient from './ApiClient';

class RustdeskAPI extends ApiClient {
  constructor() {
    super('rustdesk', { accountScoped: true });
  }

  getSettings() {
    return axios.get(`${this.url}/settings`);
  }

  updateSettings(payload) {
    return axios.patch(`${this.url}/settings`, payload);
  }

  getSession(conversationId) {
    return axios.get(`${this.url}/session`, {
      params: { conversation_id: String(conversationId) },
    });
  }

  createSession(conversationId, remoteId, password) {
    return axios.post(`${this.url}/session`, {
      conversation_id: String(conversationId),
      remote_id: String(remoteId),
      password,
    });
  }

  sendClientSetup(conversationId) {
    return axios.post(`${this.url}/client_setup`, {
      conversation_id: String(conversationId),
    });
  }
}

export default new RustdeskAPI();
