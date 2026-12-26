<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import {
  useFunctionGetter,
  useMapGetter,
  useStore,
} from 'dashboard/composables/store';
import KanbanAPI from '../api/kanban';
import { KANBAN_STEP_COLORS, nextStepColor, stepColorClasses } from './colors';
import SettingsLayout from 'dashboard/routes/dashboard/settings/SettingsLayout.vue';
import BaseSettingsHeader from 'dashboard/routes/dashboard/settings/components/BaseSettingsHeader.vue';
import SettingsToggleSection from 'dashboard/components-next/Settings/SettingsToggleSection.vue';
import Button from 'dashboard/components-next/button/Button.vue';

const INTEGRATION_ID = 'kanban';

const { t } = useI18n();
const store = useStore();
const integration = useFunctionGetter(
  'integrations/getIntegration',
  INTEGRATION_ID
);
const uiFlags = useMapGetter('integrations/getUIFlags');
const inboxes = useMapGetter('inboxes/getInboxes');
const agents = useMapGetter('agents/getAgents');

const isEnabled = computed(() => Boolean(integration.value?.enabled));
const hook = computed(() => integration.value?.hooks?.[0]);
const isLoaded = computed(() => Boolean(integration.value?.id));

const boards = ref([]);
const selectedBoardId = ref(null);
const steps = ref([]);
const newBoardName = ref('');
const newStepName = ref('');
const selectedInboxIds = ref([]);
const selectedAgentIds = ref([]);
const isSaving = ref(false);

const selectedBoard = computed(() =>
  boards.value.find(board => board.id === selectedBoardId.value)
);

const loadBoards = async () => {
  const { data } = await KanbanAPI.getBoards();
  boards.value = Array.isArray(data) ? data : data.boards || [];
  if (!selectedBoardId.value && boards.value.length) {
    selectedBoardId.value = boards.value[0].id;
  }
};

const loadBoardDetails = async () => {
  if (!selectedBoardId.value) {
    steps.value = [];
    selectedInboxIds.value = [];
    selectedAgentIds.value = [];
    return;
  }
  const { data } = await KanbanAPI.getSteps(selectedBoardId.value);
  steps.value = data.steps || data || [];
  selectedInboxIds.value = [...(selectedBoard.value?.inbox_ids || [])];
  selectedAgentIds.value = [...(selectedBoard.value?.agent_ids || [])];
};

const loadPage = async () => {
  await Promise.all([
    store.dispatch('integrations/get'),
    store.dispatch('inboxes/get'),
    store.dispatch('agents/get'),
  ]);
  if (!isEnabled.value) return;
  try {
    await loadBoards();
    await loadBoardDetails();
  } catch (error) {
    useAlert(t('KANBAN.LOAD_ERROR'));
  }
};

const toggleEnabled = async () => {
  isSaving.value = true;
  try {
    if (isEnabled.value && hook.value?.id) {
      await store.dispatch('integrations/deleteHook', {
        hookId: hook.value.id,
        appId: INTEGRATION_ID,
      });
    } else {
      await store.dispatch('integrations/createHook', {
        app_id: INTEGRATION_ID,
        settings: {},
      });
    }
    await store.dispatch('integrations/get');
    if (isEnabled.value) {
      await loadBoards();
      await loadBoardDetails();
    }
  } catch (error) {
    useAlert(t('KANBAN.SETTINGS.SAVE_ERROR'));
  } finally {
    isSaving.value = false;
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
    await KanbanAPI.createStep(selectedBoardId.value, {
      name,
      color: nextStepColor(steps.value.length),
    });
    newStepName.value = '';
    await loadBoardDetails();
  } catch (error) {
    useAlert(t('KANBAN.SAVE_ERROR'));
  }
};

const updateStepColor = async (step, color) => {
  try {
    await KanbanAPI.updateStep(selectedBoardId.value, step.id, { color });
    await loadBoardDetails();
  } catch (error) {
    useAlert(t('KANBAN.SAVE_ERROR'));
  }
};

const saveBindings = async () => {
  if (!selectedBoardId.value) return;
  try {
    await KanbanAPI.updateInboxes(
      selectedBoardId.value,
      selectedInboxIds.value
    );
    await KanbanAPI.updateAgents(selectedBoardId.value, selectedAgentIds.value);
    await loadBoards();
    useAlert(t('KANBAN.SETTINGS.SAVED'));
  } catch (error) {
    useAlert(t('KANBAN.SAVE_ERROR'));
  }
};

const toggleId = (list, id) => {
  const numericId = Number(id);
  if (list.includes(numericId)) {
    return list.filter(item => item !== numericId);
  }
  return [...list, numericId];
};

watch(selectedBoardId, () => {
  loadBoardDetails();
});

onMounted(() => {
  loadPage();
});
</script>

<template>
  <SettingsLayout
    :is-loading="uiFlags.isFetching && !isLoaded"
    :loading-message="$t('INTEGRATION_SETTINGS.LOADING')"
  >
    <template #header>
      <BaseSettingsHeader
        :title="$t('KANBAN.SETTINGS.TITLE')"
        :description="$t('KANBAN.SETTINGS.DESCRIPTION')"
        :back-button-label="$t('INTEGRATION_SETTINGS.HEADER')"
        feature-name="kanban"
      />
    </template>
    <template #body>
      <div class="flex flex-col gap-5">
        <SettingsToggleSection
          :model-value="isEnabled"
          :header="$t('KANBAN.SETTINGS.ENABLE')"
          :description="$t('KANBAN.SETTINGS.ENABLE_HELP')"
          :disabled="isSaving"
          @update:model-value="toggleEnabled"
        />

        <div v-if="isEnabled" class="flex flex-col gap-5">
          <div
            class="flex flex-col gap-3 px-4 py-4 rounded-xl outline outline-1 outline-n-container bg-n-card"
          >
            <h3 class="mb-0 text-heading-3 text-n-slate-12">
              {{ $t('KANBAN.SETTINGS.BOARDS') }}
            </h3>
            <div class="flex flex-wrap items-center gap-2">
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
              <select
                v-if="boards.length"
                v-model="selectedBoardId"
                class="rounded-lg border border-n-weak bg-n-solid-1 px-2 py-1.5 text-sm text-n-slate-12"
              >
                <option
                  v-for="board in boards"
                  :key="board.id"
                  :value="board.id"
                >
                  {{ board.name }}
                </option>
              </select>
            </div>
          </div>

          <div
            v-if="selectedBoard"
            class="flex flex-col gap-3 px-4 py-4 rounded-xl outline outline-1 outline-n-container bg-n-card"
          >
            <h3 class="mb-0 text-heading-3 text-n-slate-12">
              {{ $t('KANBAN.SETTINGS.STAGES') }}
            </h3>
            <div
              v-for="step in steps"
              :key="step.id"
              class="flex flex-wrap items-center gap-2"
            >
              <span
                class="size-3 rounded-full"
                :class="stepColorClasses(step.color).swatchClass"
              />
              <span class="text-sm text-n-slate-12">{{ step.name }}</span>
              <button
                v-for="color in KANBAN_STEP_COLORS"
                :key="color.value"
                type="button"
                class="size-5 rounded-full border border-n-weak"
                :class="color.swatchClass"
                :aria-label="$t('KANBAN.SETTINGS.STAGE_COLOR')"
                @click="updateStepColor(step, color.value)"
              />
            </div>
            <div class="flex flex-wrap items-center gap-2">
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
          </div>

          <div
            v-if="selectedBoard"
            class="flex flex-col gap-3 px-4 py-4 rounded-xl outline outline-1 outline-n-container bg-n-card"
          >
            <h3 class="mb-0 text-heading-3 text-n-slate-12">
              {{ $t('KANBAN.SETTINGS.INBOXES') }}
            </h3>
            <label
              v-for="inbox in inboxes"
              :key="inbox.id"
              class="flex items-center gap-2 text-sm text-n-slate-12"
            >
              <input
                type="checkbox"
                :checked="selectedInboxIds.includes(inbox.id)"
                @change="
                  selectedInboxIds = toggleId(selectedInboxIds, inbox.id)
                "
              />
              {{ inbox.name }}
            </label>
            <h3 class="mb-0 text-heading-3 text-n-slate-12">
              {{ $t('KANBAN.SETTINGS.AGENTS') }}
            </h3>
            <p class="mb-0 text-sm text-n-slate-11">
              {{ $t('KANBAN.SETTINGS.AGENTS_HELP') }}
            </p>
            <label
              v-for="agent in agents"
              :key="agent.id"
              class="flex items-center gap-2 text-sm text-n-slate-12"
            >
              <input
                type="checkbox"
                :checked="selectedAgentIds.includes(agent.id)"
                @change="
                  selectedAgentIds = toggleId(selectedAgentIds, agent.id)
                "
              />
              {{ agent.name }}
            </label>
            <Button
              :label="$t('KANBAN.SETTINGS.SAVE')"
              size="sm"
              @click="saveBindings"
            />
          </div>
        </div>
      </div>
    </template>
  </SettingsLayout>
</template>
