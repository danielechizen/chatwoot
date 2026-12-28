<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useStore } from 'dashboard/composables/store';
import RustdeskAPI from 'dashboard/api/rustdesk';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Input from 'dashboard/components-next/input/Input.vue';

const props = defineProps({
  chat: {
    type: Object,
    default: () => ({}),
  },
});

const { t } = useI18n();
const store = useStore();
const dialogRef = ref(null);
const remoteId = ref('');
const password = ref('');
const connectUrl = ref('');
const openMode = ref('local');
const sessionStarted = ref(false);
const isSubmitting = ref(false);
const isSendingSetup = ref(false);
const configured = ref(true);
const enabled = ref(false);

const conversationId = computed(() => props.chat?.id);
const dialogTitle = computed(() =>
  sessionStarted.value
    ? t('CONVERSATION.HEADER.RUSTDESK.CONNECT_TITLE')
    : t('CONVERSATION.HEADER.RUSTDESK.TITLE')
);
const dialogDescription = computed(() => {
  if (sessionStarted.value) {
    return openMode.value === 'web'
      ? t('CONVERSATION.HEADER.RUSTDESK.CONNECT_DESCRIPTION_WEB')
      : t('CONVERSATION.HEADER.RUSTDESK.CONNECT_DESCRIPTION');
  }

  return openMode.value === 'web'
    ? t('CONVERSATION.HEADER.RUSTDESK.DESCRIPTION_WEB')
    : t('CONVERSATION.HEADER.RUSTDESK.DESCRIPTION');
});
const confirmLabel = computed(() =>
  sessionStarted.value
    ? t('CONVERSATION.HEADER.RUSTDESK.OPEN_CONNECT')
    : t('CONVERSATION.HEADER.RUSTDESK.CONFIRM')
);

const resetForm = () => {
  remoteId.value = '';
  password.value = '';
  connectUrl.value = '';
  sessionStarted.value = false;
};

const applySettings = data => {
  enabled.value = data.enabled === true;
  configured.value = data.configured === true;
  openMode.value = data.open_mode || 'local';
};

const loadSettings = async () => {
  try {
    const { data } = await RustdeskAPI.getSettings();
    applySettings(data);
  } catch (error) {
    enabled.value = false;
    configured.value = false;
    openMode.value = 'local';
  }
};

const openDialog = async () => {
  resetForm();
  await loadSettings();
  dialogRef.value?.open();
};

onMounted(loadSettings);

const closeDialog = () => {
  resetForm();
};

const openConnectUrl = () => {
  if (!connectUrl.value) return;

  if (openMode.value === 'web') {
    window.open(connectUrl.value, '_blank', 'noopener,noreferrer');
    return;
  }

  const frame = document.createElement('iframe');
  frame.style.display = 'none';
  frame.src = connectUrl.value;
  document.body.appendChild(frame);
  window.setTimeout(() => frame.remove(), 2000);
};

const copyValue = async (value, successMessage) => {
  await navigator.clipboard.writeText(value);
  useAlert(successMessage);
};

const sendClientSetup = async () => {
  if (!configured.value) {
    useAlert(t('CONVERSATION.HEADER.RUSTDESK.NOT_CONFIGURED'));
    return;
  }

  isSendingSetup.value = true;
  try {
    await RustdeskAPI.sendClientSetup(conversationId.value);
    await store.dispatch('syncActiveConversationMessages', {
      conversationId: conversationId.value,
    });
    useAlert(t('CONVERSATION.HEADER.RUSTDESK.SETUP_SENT'));
  } catch (error) {
    const code = error?.response?.data?.error;
    if (code === 'not_configured') {
      useAlert(t('CONVERSATION.HEADER.RUSTDESK.NOT_CONFIGURED'));
    } else {
      useAlert(t('CONVERSATION.HEADER.RUSTDESK.SETUP_FAILED'));
    }
  } finally {
    isSendingSetup.value = false;
  }
};

const submitSession = async () => {
  if (sessionStarted.value) {
    openConnectUrl();
    return;
  }
  if (!configured.value) {
    useAlert(t('CONVERSATION.HEADER.RUSTDESK.NOT_CONFIGURED'));
    return;
  }
  if (!remoteId.value.trim() || !password.value) {
    useAlert(t('CONVERSATION.HEADER.RUSTDESK.MISSING_DETAILS'));
    return;
  }

  isSubmitting.value = true;
  try {
    const { data } = await RustdeskAPI.createSession(
      conversationId.value,
      remoteId.value.trim(),
      password.value
    );
    connectUrl.value = data.session.connect_url;
    openMode.value = data.session.open_mode || openMode.value;
    sessionStarted.value = true;
    await store.dispatch('syncActiveConversationMessages', {
      conversationId: conversationId.value,
    });
    useAlert(t('CONVERSATION.HEADER.RUSTDESK.CREATED'));
  } catch (error) {
    const code = error?.response?.data?.error;
    if (code === 'not_configured') {
      useAlert(t('CONVERSATION.HEADER.RUSTDESK.NOT_CONFIGURED'));
    } else {
      useAlert(t('CONVERSATION.HEADER.RUSTDESK.FAILED'));
    }
  } finally {
    isSubmitting.value = false;
  }
};
</script>

<template>
  <div>
    <template v-if="enabled">
      <Button
        v-tooltip.bottom="t('CONVERSATION.HEADER.RUSTDESK.BUTTON')"
        icon="i-lucide-monitor-up"
        slate
        faded
        sm
        :label="t('CONVERSATION.HEADER.RUSTDESK.BUTTON')"
        class="hidden md:inline-flex"
        @click="openDialog"
      />
      <Button
        v-tooltip.bottom="t('CONVERSATION.HEADER.RUSTDESK.BUTTON')"
        icon="i-lucide-monitor-up"
        slate
        faded
        sm
        class="md:hidden"
        @click="openDialog"
      />
    </template>
    <Dialog
      ref="dialogRef"
      width="md"
      :title="dialogTitle"
      :description="dialogDescription"
      :confirm-button-label="confirmLabel"
      :disable-confirm-button="isSubmitting || isSendingSetup || !configured"
      :is-loading="isSubmitting"
      @confirm="submitSession"
      @close="closeDialog"
    >
      <div v-if="sessionStarted" class="flex flex-col gap-3">
        <Input
          :model-value="remoteId"
          :label="t('CONVERSATION.HEADER.RUSTDESK.REMOTE_ID')"
          disabled
        />
        <Input
          :model-value="password"
          type="password"
          :label="t('CONVERSATION.HEADER.RUSTDESK.PASSWORD')"
          disabled
        />
        <div class="flex flex-wrap gap-2">
          <Button
            type="button"
            slate
            faded
            :label="t('CONVERSATION.HEADER.RUSTDESK.COPY_ID')"
            @click="
              copyValue(
                remoteId,
                t('CONVERSATION.HEADER.RUSTDESK.COPY_ID_SUCCESS')
              )
            "
          />
          <Button
            type="button"
            slate
            faded
            :label="t('CONVERSATION.HEADER.RUSTDESK.COPY_PASSWORD')"
            @click="
              copyValue(
                password,
                t('CONVERSATION.HEADER.RUSTDESK.COPY_PASSWORD_SUCCESS')
              )
            "
          />
        </div>
      </div>
      <div v-else class="flex flex-col gap-3">
        <p v-if="!configured" class="mb-0 text-sm text-n-slate-11">
          {{ t('CONVERSATION.HEADER.RUSTDESK.NOT_CONFIGURED') }}
        </p>
        <div>
          <Button
            type="button"
            slate
            faded
            :label="t('CONVERSATION.HEADER.RUSTDESK.SEND_SETUP')"
            :is-loading="isSendingSetup"
            :disabled="!configured || isSubmitting"
            @click="sendClientSetup"
          />
        </div>
        <Input
          v-model="remoteId"
          :label="t('CONVERSATION.HEADER.RUSTDESK.REMOTE_ID')"
          :placeholder="t('CONVERSATION.HEADER.RUSTDESK.REMOTE_ID_PLACEHOLDER')"
        />
        <Input
          v-model="password"
          type="password"
          :label="t('CONVERSATION.HEADER.RUSTDESK.PASSWORD')"
          :placeholder="t('CONVERSATION.HEADER.RUSTDESK.PASSWORD_PLACEHOLDER')"
        />
      </div>
    </Dialog>
  </div>
</template>
