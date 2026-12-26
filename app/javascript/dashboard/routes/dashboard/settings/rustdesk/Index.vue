<script setup>
import { onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import RustdeskAPI from 'dashboard/api/rustdesk';
import SettingsLayout from '../SettingsLayout.vue';
import BaseSettingsHeader from '../components/BaseSettingsHeader.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Button from 'dashboard/components-next/button/Button.vue';

const { t } = useI18n();
const isLoading = ref(true);
const isSaving = ref(false);
const hbbsHost = ref('');
const publicKey = ref('');
const sessionExpiryMinutes = ref(30);

const loadSettings = async () => {
  isLoading.value = true;
  try {
    const { data } = await RustdeskAPI.getSettings();
    hbbsHost.value = data.hbbs_host || '';
    publicKey.value = data.public_key || '';
    sessionExpiryMinutes.value = data.session_expiry_minutes || 30;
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
      hbbs_host: hbbsHost.value,
      public_key: publicKey.value,
      session_expiry_minutes: Number(sessionExpiryMinutes.value),
    });
    hbbsHost.value = data.hbbs_host || '';
    publicKey.value = data.public_key || '';
    sessionExpiryMinutes.value = data.session_expiry_minutes || 30;
    useAlert(t('RUSTDESK_SETTINGS.SAVE_SUCCESS'));
  } catch (error) {
    useAlert(t('RUSTDESK_SETTINGS.SAVE_ERROR'));
  } finally {
    isSaving.value = false;
  }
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
        <p class="mb-0 text-sm text-n-slate-11">
          {{ t('RUSTDESK_SETTINGS.NO_SESSION_API') }}
        </p>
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
