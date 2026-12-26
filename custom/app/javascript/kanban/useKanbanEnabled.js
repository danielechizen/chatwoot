import { computed } from 'vue';
import { useFunctionGetter, useStore } from 'dashboard/composables/store';

export const useKanbanEnabled = () => {
  const store = useStore();
  const integration = useFunctionGetter(
    'integrations/getIntegration',
    'kanban'
  );
  const isEnabled = computed(() => Boolean(integration.value?.enabled));

  const loadKanbanIntegration = () => store.dispatch('integrations/get');

  return { isEnabled, loadKanbanIntegration };
};
