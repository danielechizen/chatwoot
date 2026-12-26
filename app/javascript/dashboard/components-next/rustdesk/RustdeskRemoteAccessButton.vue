<script setup>
import { computed, ref } from 'vue';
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
const isSubmitting = ref(false);
const isSendingSetup = ref(false);
const configured = ref(true);

const conversationId = computed(() => props.chat?.id);

const resetForm = () => {
  remoteId.value = '';
  password.value = '';
};

const openDialog = async () => {
  resetForm();
  try {
    const { data } = await RustdeskAPI.getSettings();
    configured.value = data.configured === true;
  } catch (error) {
    configured.value = false;
  }
  dialogRef.value?.open();
};

const closeDialog = () => {
  resetForm();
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
    await RustdeskAPI.createSession(
      conversationId.value,
      remoteId.value.trim(),
      password.value
    );
    await store.dispatch('syncActiveConversationMessages', {
      conversationId: conversationId.value,
    });
    useAlert(t('CONVERSATION.HEADER.RUSTDESK.CREATED'));
    dialogRef.value?.close();
    resetForm();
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
    <Dialog
      ref="dialogRef"
      width="md"
      :title="t('CONVERSATION.HEADER.RUSTDESK.TITLE')"
      :description="t('CONVERSATION.HEADER.RUSTDESK.DESCRIPTION')"
      :confirm-button-label="t('CONVERSATION.HEADER.RUSTDESK.CONFIRM')"
      :disable-confirm-button="isSubmitting || isSendingSetup || !configured"
      :is-loading="isSubmitting"
      @confirm="submitSession"
      @close="closeDialog"
    >
      <div class="flex flex-col gap-3">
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
