/* global axios */
import ApiClient from 'dashboard/api/ApiClient';

class KanbanAPI extends ApiClient {
  constructor() {
    super('kanban', { accountScoped: true });
  }

  getBoards() {
    return axios.get(`${this.url}/boards`);
  }

  createBoard(board) {
    return axios.post(`${this.url}/boards`, { board });
  }

  updateBoard(boardId, board) {
    return axios.patch(`${this.url}/boards/${boardId}`, { board });
  }

  deleteBoard(boardId) {
    return axios.delete(`${this.url}/boards/${boardId}`);
  }

  getSteps(boardId) {
    return axios.get(`${this.url}/boards/${boardId}/steps`);
  }

  createStep(boardId, step) {
    return axios.post(`${this.url}/boards/${boardId}/steps`, { step });
  }

  updateStep(boardId, stepId, step) {
    return axios.patch(`${this.url}/boards/${boardId}/steps/${stepId}`, {
      step,
    });
  }

  deleteStep(boardId, stepId) {
    return axios.delete(`${this.url}/boards/${boardId}/steps/${stepId}`);
  }

  updateInboxes(boardId, inboxIds) {
    return axios.post(`${this.url}/boards/${boardId}/update_inboxes`, {
      inbox_ids: inboxIds,
    });
  }

  updateAgents(boardId, agentIds) {
    return axios.post(`${this.url}/boards/${boardId}/update_agents`, {
      agent_ids: agentIds,
    });
  }

  getTasks(boardId) {
    return axios.get(`${this.url}/tasks`, { params: { board_id: boardId } });
  }

  getTask(taskId) {
    return axios.get(`${this.url}/tasks/${taskId}`);
  }

  createTask(task) {
    return axios.post(`${this.url}/tasks`, { task });
  }

  updateTask(taskId, task) {
    return axios.patch(`${this.url}/tasks/${taskId}`, { task });
  }

  moveTask(taskId, boardStepId, insertBeforeTaskId) {
    const payload = { board_step_id: boardStepId };
    if (insertBeforeTaskId) {
      payload.insert_before_task_id = insertBeforeTaskId;
    }
    return axios.post(`${this.url}/tasks/${taskId}/move`, payload);
  }
}

export default new KanbanAPI();
