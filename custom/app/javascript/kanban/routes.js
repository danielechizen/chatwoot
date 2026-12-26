import { frontendURL } from 'dashboard/helper/URLHelper';
import BoardView from './BoardView.vue';

export const routes = [
  {
    path: frontendURL('accounts/:accountId/kanban'),
    name: 'kanban_board',
    component: BoardView,
    meta: {
      permissions: ['administrator', 'agent'],
    },
  },
];
