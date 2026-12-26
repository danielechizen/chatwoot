<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import SettingsLayout from 'dashboard/routes/dashboard/settings/SettingsLayout.vue';
import BaseSettingsHeader from 'dashboard/routes/dashboard/settings/components/BaseSettingsHeader.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import TagMultiSelectComboBox from 'dashboard/components-next/combobox/TagMultiSelectComboBox.vue';
import WhatsappCallingAPI from 'custom/api/whatsappCalling';

const { t } = useI18n();
const isLoading = ref(true);
const isSaving = ref(false);
const enabled = ref(false);
const recordingEnabled = ref(true);
const inboxes = ref([]);
const selectedInboxIds = ref([]);

const inboxOptions = computed(() =>
  inboxes.value.map(inbox => ({
    value: inbox.id,
    label: inbox.name,
  }))
);

const applySettings = data => {
  enabled.value = data.enabled === true;
  inboxes.value = data.inboxes || [];
  selectedInboxIds.value = inboxes.value
    .filter(inbox => inbox.enabled)
    .map(inbox => inbox.id);
  const selected = inboxes.value.filter(inbox => inbox.enabled);
  recordingEnabled.value =
    selected.length === 0 || selected.every(inbox => inbox.recording_enabled);
};

const loadSettings = async () => {
  isLoading.value = true;
  try {
    const { data } = await WhatsappCallingAPI.getSettings();
    applySettings(data);
  } catch (error) {
    useAlert(t('LEAF_WHATSAPP_CALLING.LOAD_ERROR'));
  } finally {
    isLoading.value = false;
  }
};

const saveSettings = async () => {
  isSaving.value = true;
  try {
    const { data } = await WhatsappCallingAPI.updateSettings({
      enabled: enabled.value,
      inboxes: inboxes.value.map(inbox => ({
        id: inbox.id,
        enabled: selectedInboxIds.value.includes(inbox.id),
        recording_enabled: recordingEnabled.value,
      })),
    });
    applySettings(data);
    useAlert(t('LEAF_WHATSAPP_CALLING.SAVE_SUCCESS'));
  } catch (error) {
    useAlert(t('LEAF_WHATSAPP_CALLING.SAVE_ERROR'));
  } finally {
    isSaving.value = false;
  }
};

onMounted(loadSettings);
</script>

<template>
  <SettingsLayout
    :is-loading="isLoading"
    :loading-message="t('LEAF_WHATSAPP_CALLING.LOADING')"
  >
    <template #header>
      <BaseSettingsHeader
        :title="t('LEAF_WHATSAPP_CALLING.TITLE')"
        :description="t('LEAF_WHATSAPP_CALLING.DESCRIPTION')"
      />
    </template>
    <template #body>
      <div class="flex flex-col gap-4">
        <label class="flex items-center gap-2 text-sm text-n-slate-12">
          <input v-model="enabled" type="checkbox" />
          {{ t('LEAF_WHATSAPP_CALLING.ENABLE') }}
        </label>
        <div class="flex flex-col min-w-0 gap-1">
          <span class="mb-0.5 text-sm font-medium text-n-slate-12">
            {{ t('LEAF_WHATSAPP_CALLING.INBOXES') }}
          </span>
          <TagMultiSelectComboBox
            v-model="selectedInboxIds"
            :options="inboxOptions"
            :placeholder="t('LEAF_WHATSAPP_CALLING.INBOXES_PLACEHOLDER')"
            :search-placeholder="t('LEAF_WHATSAPP_CALLING.INBOXES_SEARCH')"
            :empty-state="t('LEAF_WHATSAPP_CALLING.INBOXES_EMPTY')"
          />
        </div>
        <label class="flex items-center gap-2 text-sm text-n-slate-12">
          <input v-model="recordingEnabled" type="checkbox" />
          {{ t('LEAF_WHATSAPP_CALLING.RECORDING') }}
        </label>
        <Button
          :label="t('LEAF_WHATSAPP_CALLING.SAVE')"
          :is-loading="isSaving"
          @click="saveSettings"
        />
      </div>
    </template>
  </SettingsLayout>
</template>
