<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import RustdeskAPI from 'dashboard/api/rustdesk';
import SettingsLayout from '../SettingsLayout.vue';
import BaseSettingsHeader from '../components/BaseSettingsHeader.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';

const { t } = useI18n();
const isLoading = ref(true);
const isSaving = ref(false);
const enabled = ref(false);
const hbbsHost = ref('');
const publicKey = ref('');
const sessionExpiryMinutes = ref(30);
const openMode = ref('local');
const clientSetupUrl = ref('');
const openModeOptions = computed(() => [
  { value: 'local', label: t('RUSTDESK_SETTINGS.OPEN_MODE_LOCAL') },
  { value: 'web', label: t('RUSTDESK_SETTINGS.OPEN_MODE_WEB') },
]);

const loadSettings = async () => {
  isLoading.value = true;
  try {
    const { data } = await RustdeskAPI.getSettings();
    enabled.value = data.enabled === true;
    hbbsHost.value = data.hbbs_host || '';
    publicKey.value = data.public_key || '';
    sessionExpiryMinutes.value = data.session_expiry_minutes || 30;
    openMode.value = data.open_mode || 'local';
    clientSetupUrl.value = data.client_setup_url || '';
  } catch (error) {
    useAlert(t('RUSTDESK_SETTINGS.LOAD_ERROR'));
  } finally {
    isLoading.value = false;
  }
};

const saveSettings = async () => {
  isSaving.value = true;
  try {
    const { data } = await RustdeskAPI.updateSettings({
      enabled: enabled.value,
      hbbs_host: hbbsHost.value,
      public_key: publicKey.value,
      session_expiry_minutes: Number(sessionExpiryMinutes.value),
      open_mode: openMode.value,
    });
    enabled.value = data.enabled === true;
    hbbsHost.value = data.hbbs_host || '';
    publicKey.value = data.public_key || '';
    sessionExpiryMinutes.value = data.session_expiry_minutes || 30;
    openMode.value = data.open_mode || 'local';
    clientSetupUrl.value = data.client_setup_url || '';
    useAlert(t('RUSTDESK_SETTINGS.SAVE_SUCCESS'));
  } catch (error) {
    useAlert(t('RUSTDESK_SETTINGS.SAVE_ERROR'));
  } finally {
    isSaving.value = false;
  }
};

const copySetupUrl = async () => {
  if (!clientSetupUrl.value) return;

  await navigator.clipboard.writeText(clientSetupUrl.value);
  useAlert(t('RUSTDESK_SETTINGS.COPY_SETUP_SUCCESS'));
};

onMounted(loadSettings);
</script>

<template>
  <SettingsLayout
    :is-loading="isLoading"
    :loading-message="t('RUSTDESK_SETTINGS.LOADING')"
  >
    <template #header>
      <BaseSettingsHeader
        :title="t('RUSTDESK_SETTINGS.TITLE')"
        :description="t('RUSTDESK_SETTINGS.DESCRIPTION')"
      />
    </template>
    <template #body>
      <form
        class="flex flex-col max-w-2xl gap-4"
        @submit.prevent="saveSettings"
      >
        <div class="flex items-center justify-between gap-4">
          <div class="flex flex-col gap-1">
            <span class="text-sm font-medium text-n-slate-12">
              {{ t('RUSTDESK_SETTINGS.ENABLE') }}
            </span>
            <p class="mb-0 text-sm text-n-slate-11">
              {{ t('RUSTDESK_SETTINGS.ENABLE_HELP') }}
            </p>
          </div>
          <Switch
            v-model="enabled"
            :aria-label="t('RUSTDESK_SETTINGS.ENABLE')"
          />
        </div>
        <Input
          v-model="hbbsHost"
          :label="t('RUSTDESK_SETTINGS.HBBS_HOST')"
          :placeholder="t('RUSTDESK_SETTINGS.HBBS_HOST_PLACEHOLDER')"
        />
        <Input
          v-model="publicKey"
          :label="t('RUSTDESK_SETTINGS.PUBLIC_KEY')"
          :placeholder="t('RUSTDESK_SETTINGS.PUBLIC_KEY_PLACEHOLDER')"
        />
        <Input
          v-model="sessionExpiryMinutes"
          type="number"
          min="5"
          max="480"
          :label="t('RUSTDESK_SETTINGS.EXPIRY')"
          :message="t('RUSTDESK_SETTINGS.EXPIRY_HELP')"
        />
        <label class="flex flex-col gap-1 text-sm text-n-slate-12">
          {{ t('RUSTDESK_SETTINGS.OPEN_MODE') }}
          <Select
            v-model="openMode"
            :options="openModeOptions"
            full-width
            :aria-label="t('RUSTDESK_SETTINGS.OPEN_MODE')"
          />
        </label>
        <p class="mb-0 text-sm text-n-slate-11">
          {{ t('RUSTDESK_SETTINGS.OPEN_MODE_HELP') }}
        </p>
        <p class="mb-0 text-sm text-n-slate-11">
          {{ t('RUSTDESK_SETTINGS.NO_SESSION_API') }}
        </p>
        <p class="mb-0 text-sm text-n-slate-11">
          {{ t('RUSTDESK_SETTINGS.CLIENT_SETUP') }}
        </p>
        <div v-if="clientSetupUrl" class="flex flex-col gap-2">
          <Input
            :model-value="clientSetupUrl"
            :label="t('RUSTDESK_SETTINGS.CLIENT_SETUP_URL')"
            disabled
          />
          <div>
            <Button
              type="button"
              slate
              faded
              :label="t('RUSTDESK_SETTINGS.COPY_SETUP_URL')"
              @click="copySetupUrl"
            />
          </div>
        </div>
        <div>
          <Button
            type="submit"
            :label="t('RUSTDESK_SETTINGS.SAVE')"
            :is-loading="isSaving"
          />
        </div>
      </form>
    </template>
  </SettingsLayout>
</template>
