<script setup>
import { onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import SettingsLayout from 'dashboard/routes/dashboard/settings/SettingsLayout.vue';
import BaseSettingsHeader from 'dashboard/routes/dashboard/settings/components/BaseSettingsHeader.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import WhatsappCallingAPI from 'custom/api/whatsappCalling';

const { t } = useI18n();
const isLoading = ref(true);
const isSaving = ref(false);
const enabled = ref(false);
const livekitUrl = ref('');
const livekitApiKey = ref('');
const livekitApiSecret = ref('');
const connectorUrl = ref('');
const connectorToken = ref('');
const recordingDirectory = ref('');
const inboxes = ref([]);

const loadSettings = async () => {
  isLoading.value = true;
  try {
    const { data } = await WhatsappCallingAPI.getSettings();
    enabled.value = data.enabled === true;
    livekitUrl.value = data.livekit_url || '';
    livekitApiKey.value = data.livekit_api_key || '';
    connectorUrl.value = data.connector_url || '';
    recordingDirectory.value = data.recording_directory || '';
    inboxes.value = data.inboxes || [];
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
      livekit_url: livekitUrl.value,
      livekit_api_key: livekitApiKey.value,
      livekit_api_secret: livekitApiSecret.value,
      connector_url: connectorUrl.value,
      connector_token: connectorToken.value,
      recording_directory: recordingDirectory.value,
      inboxes: inboxes.value,
    });
    enabled.value = data.enabled === true;
    inboxes.value = data.inboxes || [];
    livekitApiSecret.value = '';
    connectorToken.value = '';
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
        <Input
          v-model="livekitUrl"
          :label="t('LEAF_WHATSAPP_CALLING.LIVEKIT_URL')"
        />
        <Input
          v-model="livekitApiKey"
          :label="t('LEAF_WHATSAPP_CALLING.LIVEKIT_API_KEY')"
        />
        <Input
          v-model="livekitApiSecret"
          type="password"
          :label="t('LEAF_WHATSAPP_CALLING.LIVEKIT_API_SECRET')"
        />
        <Input
          v-model="connectorUrl"
          :label="t('LEAF_WHATSAPP_CALLING.CONNECTOR_URL')"
        />
        <Input
          v-model="connectorToken"
          type="password"
          :label="t('LEAF_WHATSAPP_CALLING.CONNECTOR_TOKEN')"
        />
        <Input
          v-model="recordingDirectory"
          :label="t('LEAF_WHATSAPP_CALLING.RECORDING_DIRECTORY')"
        />
        <div class="flex flex-col gap-2">
          <p class="mb-0 text-sm font-medium text-n-slate-12">
            {{ t('LEAF_WHATSAPP_CALLING.INBOXES') }}
          </p>
          <div
            v-for="inbox in inboxes"
            :key="inbox.id"
            class="flex flex-col gap-1"
          >
            <label class="flex items-center gap-2 text-sm text-n-slate-12">
              <input v-model="inbox.enabled" type="checkbox" />
              {{ inbox.name }}
            </label>
            <label class="flex items-center gap-2 text-sm text-n-slate-11 ms-6">
              <input v-model="inbox.recording_enabled" type="checkbox" />
              {{ t('LEAF_WHATSAPP_CALLING.RECORDING') }}
            </label>
          </div>
        </div>
        <Button
          :label="t('LEAF_WHATSAPP_CALLING.SAVE')"
          :is-loading="isSaving"
          @click="saveSettings"
        />
      </div>
    </template>
  </SettingsLayout>
</template>
