<script setup>
import { computed, onMounted, onUnmounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { emitter } from 'shared/helpers/mitt';
import Draggable from 'vuedraggable';
import KanbanAPI from '../api/kanban';
import { KANBAN_TASK_DELETED, KANBAN_TASK_UPDATED } from './cable';
import Button from 'dashboard/components-next/button/Button.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';

const { t } = useI18n();
const { isAdmin } = useAdmin();

const isLoading = ref(false);
const boards = ref([]);
const selectedBoardId = ref(null);
const steps = ref([]);
const tasks = ref([]);
const columnTasks = ref({});
const newBoardName = ref('');
const newStepName = ref('');
const newTaskTitle = ref('');
const newTaskStepId = ref('');

const selectedBoard = computed(() =>
  boards.value.find(board => board.id === selectedBoardId.value)
);

const rebuildColumns = () => {
  const nextColumns = {};
  steps.value.forEach(step => {
    nextColumns[step.id] = tasks.value
      .filter(task => task.board_step_id === step.id)
      .sort((left, right) => left.position - right.position);
  });
  columnTasks.value = nextColumns;
};

const loadBoards = async () => {
  const { data } = await KanbanAPI.getBoards();
  boards.value = Array.isArray(data) ? data : data.boards || data.payload || [];
  if (!selectedBoardId.value && boards.value.length) {
    selectedBoardId.value = boards.value[0].id;
  }
};

const loadBoardData = async () => {
  if (!selectedBoardId.value) {
    steps.value = [];
    tasks.value = [];
    return;
  }
  const [stepsResponse, tasksResponse] = await Promise.all([
    KanbanAPI.getSteps(selectedBoardId.value),
    KanbanAPI.getTasks(selectedBoardId.value),
  ]);
  const stepsPayload = stepsResponse.data;
  steps.value =
    stepsPayload.steps || stepsPayload.payload || stepsPayload || [];
  tasks.value = tasksResponse.data.tasks || [];
  rebuildColumns();
  if (!newTaskStepId.value && steps.value.length) {
    newTaskStepId.value = steps.value[0].id;
  }
};

const loadPage = async () => {
  isLoading.value = true;
  try {
    await loadBoards();
    await loadBoardData();
  } catch (error) {
    useAlert(t('KANBAN.LOAD_ERROR'));
  } finally {
    isLoading.value = false;
  }
};

const createBoard = async () => {
  const name = newBoardName.value.trim();
  if (!name) return;
  try {
    const { data } = await KanbanAPI.createBoard({ name });
    newBoardName.value = '';
    await loadBoards();
    selectedBoardId.value = data.id;
  } catch (error) {
    useAlert(t('KANBAN.SAVE_ERROR'));
  }
};

const createStep = async () => {
  const name = newStepName.value.trim();
  if (!name || !selectedBoardId.value) return;
  try {
    await KanbanAPI.createStep(selectedBoardId.value, { name });
    newStepName.value = '';
    await loadBoardData();
  } catch (error) {
    useAlert(t('KANBAN.SAVE_ERROR'));
  }
};

const createTask = async () => {
  const title = newTaskTitle.value.trim();
  if (!title || !selectedBoardId.value || !newTaskStepId.value) return;
  try {
    await KanbanAPI.createTask({
      board_id: selectedBoardId.value,
      board_step_id: Number(newTaskStepId.value),
      title,
    });
    newTaskTitle.value = '';
    await loadBoardData();
  } catch (error) {
    useAlert(t('KANBAN.SAVE_ERROR'));
  }
};

const onDragChange = async (stepId, event) => {
  const moved = event.added || event.moved;
  if (!moved) return;
  const nextTask = (columnTasks.value[stepId] || [])[moved.newIndex + 1];
  try {
    await KanbanAPI.moveTask(moved.element.id, stepId, nextTask?.id);
    await loadBoardData();
  } catch (error) {
    useAlert(t('KANBAN.MOVE_ERROR'));
    await loadBoardData();
  }
};

const upsertTask = updatedTask => {
  if (!updatedTask || updatedTask.board_id !== selectedBoardId.value) {
    if (updatedTask?.id) {
      tasks.value = tasks.value.filter(task => task.id !== updatedTask.id);
      rebuildColumns();
    }
    return;
  }
  const index = tasks.value.findIndex(task => task.id === updatedTask.id);
  if (index === -1) {
    tasks.value = [...tasks.value, updatedTask];
  } else {
    const nextTasks = [...tasks.value];
    nextTasks[index] = updatedTask;
    tasks.value = nextTasks;
  }
  rebuildColumns();
};

const removeTask = deletedTask => {
  tasks.value = tasks.value.filter(task => task.id !== deletedTask.id);
  rebuildColumns();
};

watch(selectedBoardId, () => {
  loadBoardData();
});

onMounted(() => {
  loadPage();
  emitter.on(KANBAN_TASK_UPDATED, upsertTask);
  emitter.on(KANBAN_TASK_DELETED, removeTask);
});

onUnmounted(() => {
  emitter.off(KANBAN_TASK_UPDATED, upsertTask);
  emitter.off(KANBAN_TASK_DELETED, removeTask);
});
</script>

<template>
  <div class="flex flex-col w-full h-full bg-n-background">
    <div
      class="flex items-center justify-between gap-3 px-6 py-4 border-b border-n-weak"
    >
      <h1 class="mb-0 text-xl font-medium text-n-slate-12">
        {{ $t('KANBAN.TITLE') }}
      </h1>
      <div class="flex items-center gap-2">
        <select
          v-if="boards.length"
          v-model="selectedBoardId"
          class="rounded-lg border border-n-weak bg-n-solid-1 px-2 py-1.5 text-sm text-n-slate-12"
        >
          <option v-for="board in boards" :key="board.id" :value="board.id">
            {{ board.name }}
          </option>
        </select>
        <template v-if="isAdmin">
          <input
            v-model="newBoardName"
            class="rounded-lg border border-n-weak bg-n-solid-1 px-2 py-1.5 text-sm text-n-slate-12"
            :placeholder="$t('KANBAN.BOARD_NAME')"
          />
          <Button
            :label="$t('KANBAN.CREATE_BOARD')"
            size="sm"
            @click="createBoard"
          />
        </template>
      </div>
    </div>

    <div v-if="isLoading" class="flex items-center justify-center flex-1">
      <Spinner />
    </div>
    <div
      v-else-if="!selectedBoard"
      class="flex items-center justify-center flex-1 text-sm text-n-slate-11"
    >
      {{ $t('KANBAN.EMPTY') }}
    </div>
    <div v-else class="flex flex-col flex-1 min-h-0">
      <div
        v-if="isAdmin"
        class="flex flex-wrap items-center gap-2 px-6 py-3 border-b border-n-weak"
      >
        <input
          v-model="newStepName"
          class="rounded-lg border border-n-weak bg-n-solid-1 px-2 py-1.5 text-sm text-n-slate-12"
          :placeholder="$t('KANBAN.STEP_NAME')"
        />
        <Button
          :label="$t('KANBAN.CREATE_STEP')"
          size="sm"
          @click="createStep"
        />
      </div>
      <div
        class="flex flex-wrap items-center gap-2 px-6 py-3 border-b border-n-weak"
      >
        <input
          v-model="newTaskTitle"
          class="rounded-lg border border-n-weak bg-n-solid-1 px-2 py-1.5 text-sm text-n-slate-12"
          :placeholder="$t('KANBAN.TASK_TITLE')"
        />
        <select
          v-model="newTaskStepId"
          class="rounded-lg border border-n-weak bg-n-solid-1 px-2 py-1.5 text-sm text-n-slate-12"
        >
          <option v-for="step in steps" :key="step.id" :value="step.id">
            {{ step.name }}
          </option>
        </select>
        <Button
          :label="$t('KANBAN.CREATE_TASK')"
          size="sm"
          @click="createTask"
        />
      </div>
      <div class="flex flex-1 gap-4 p-6 overflow-x-auto">
        <div
          v-for="step in steps"
          :key="step.id"
          class="flex flex-col w-72 min-w-72 rounded-xl bg-n-solid-2"
        >
          <div class="px-3 py-2 text-sm font-medium text-n-slate-12">
            {{ step.name }}
          </div>
          <Draggable
            v-model="columnTasks[step.id]"
            group="kanban-tasks"
            item-key="id"
            class="flex flex-col gap-2 px-3 pb-3 min-h-24"
            @change="event => onDragChange(step.id, event)"
          >
            <template #item="{ element }">
              <div class="p-3 rounded-lg bg-n-solid-1 border border-n-weak">
                <p class="mb-1 text-sm text-n-slate-12">{{ element.title }}</p>
                <p v-if="element.priority" class="mb-0 text-xs text-n-slate-11">
                  {{ element.priority }}
                </p>
              </div>
            </template>
          </Draggable>
        </div>
      </div>
    </div>
  </div>
</template>
