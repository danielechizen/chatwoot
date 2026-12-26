import { frontendURL } from 'dashboard/helper/URLHelper';
import CallsView from './CallsView.vue';

export const routes = [
  {
    path: frontendURL('accounts/:accountId/whatsapp-calls'),
    name: 'leaf_whatsapp_calls_index',
    component: CallsView,
    meta: {
      permissions: ['administrator', 'agent'],
    },
  },
];
