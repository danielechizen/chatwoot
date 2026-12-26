<script setup>
import { computed, onMounted, onUnmounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useMapGetter } from 'dashboard/composables/store';
import { emitter } from 'shared/helpers/mitt';
import KanbanAPI from '../api/kanban';
import { KANBAN_TASK_UPDATED } from './cable';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';

const props = defineProps({
  conversationId: {
    type: [Number, String],
    required: true,
  },
});

const { t } = useI18n();
const currentChat = useMapGetter('getSelectedChat');
const isLoading = ref(false);
const isMoving = ref(false);
const steps = ref([]);
const task = ref(null);

const moveToStep = async stepId => {
  if (
    !task.value?.id ||
    !stepId ||
    Number(stepId) === task.value.board_step_id
  ) {
    return;
  }
  isMoving.value = true;
  try {
    const { data } = await KanbanAPI.moveTask(task.value.id, Number(stepId));
    task.value = data;
  } catch (error) {
    useAlert(t('KANBAN.SIDEBAR.MOVE_ERROR'));
  } finally {
    isMoving.value = false;
  }
};

const selectedStepId = computed({
  get: () => task.value?.board_step_id || '',
  set: value => {
    moveToStep(value);
  },
});

const loadSteps = async boardId => {
  if (!boardId) {
    steps.value = [];
    return;
  }
  const { data } = await KanbanAPI.getSteps(boardId);
  steps.value = data.steps || data.payload || data || [];
};

const syncFromConversation = async () => {
  const conversationTask = currentChat.value?.kanban_task;
  task.value = conversationTask || null;
  if (conversationTask?.board_id) {
    await loadSteps(conversationTask.board_id);
  } else {
    steps.value = [];
  }
};

const loadPanel = async () => {
  isLoading.value = true;
  try {
    await syncFromConversation();
    if (task.value?.id && !task.value.board_id) {
      const { data } = await KanbanAPI.getTask(task.value.id);
      task.value = data;
      await loadSteps(data.board_id);
    }
  } catch (error) {
    useAlert(t('KANBAN.SIDEBAR.LOAD_ERROR'));
  } finally {
    isLoading.value = false;
  }
};

const onTaskUpdated = updatedTask => {
  if (!updatedTask) return;
  const conversationIds = updatedTask.conversation_ids || [];
  if (
    updatedTask.id === task.value?.id ||
    conversationIds.includes(Number(props.conversationId))
  ) {
    task.value = updatedTask;
  }
};

watch(
  () => [props.conversationId, currentChat.value?.kanban_task],
  () => {
    loadPanel();
  }
);

onMounted(() => {
  loadPanel();
  emitter.on(KANBAN_TASK_UPDATED, onTaskUpdated);
});

onUnmounted(() => {
  emitter.off(KANBAN_TASK_UPDATED, onTaskUpdated);
});
</script>

<template>
  <div class="flex flex-col gap-3 px-2 py-1">
    <div v-if="isLoading" class="flex justify-center py-4">
      <Spinner />
    </div>
    <p v-else-if="!task" class="mb-0 text-sm text-n-slate-11">
      {{ $t('KANBAN.SIDEBAR.EMPTY') }}
    </p>
    <template v-else>
      <div class="flex flex-col gap-1">
        <span class="text-xs text-n-slate-11">{{
          $t('KANBAN.SIDEBAR.BOARD')
        }}</span>
        <span class="text-sm text-n-slate-12">{{ task.board?.name }}</span>
      </div>
      <div class="flex flex-col gap-1">
        <span class="text-xs text-n-slate-11">{{
          $t('KANBAN.SIDEBAR.CARD')
        }}</span>
        <span class="text-sm text-n-slate-12">{{ task.title }}</span>
      </div>
      <label class="flex flex-col gap-1 text-xs text-n-slate-11">
        {{ $t('KANBAN.SIDEBAR.STEP') }}
        <select
          v-model="selectedStepId"
          class="rounded-lg border border-n-weak bg-n-solid-1 px-2 py-1.5 text-sm text-n-slate-12"
          :disabled="isMoving"
        >
          <option v-for="step in steps" :key="step.id" :value="step.id">
            {{ step.name }}
          </option>
        </select>
      </label>
    </template>
  </div>
</template>
