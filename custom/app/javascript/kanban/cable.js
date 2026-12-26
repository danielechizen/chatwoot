import { emitter } from 'shared/helpers/mitt';

export const KANBAN_TASK_UPDATED = 'KANBAN_TASK_UPDATED';
export const KANBAN_TASK_DELETED = 'KANBAN_TASK_DELETED';

export const onKanbanTaskUpdated = data => {
  emitter.emit(KANBAN_TASK_UPDATED, data);
};

export const onKanbanTaskDeleted = data => {
  emitter.emit(KANBAN_TASK_DELETED, data);
};
