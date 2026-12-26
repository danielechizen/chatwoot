<script setup>
import { onMounted, onUnmounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { emitter } from 'shared/helpers/mitt';
import Button from 'dashboard/components-next/button/Button.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import WhatsappCallingAPI from 'custom/api/whatsappCalling';
import { LEAF_WHATSAPP_CALL_UPDATED, joinLeafWhatsappCall } from './cable';

const { t } = useI18n();
const router = useRouter();
const { isAdmin } = useAdmin();
const isLoading = ref(true);
const calls = ref([]);
const listeningId = ref(null);

const activeStatuses = ['in_progress', 'transferring'];

const loadCalls = async () => {
  isLoading.value = true;
  try {
    const { data } = await WhatsappCallingAPI.listCallHistory();
    calls.value = data || [];
  } catch (error) {
    useAlert(t('LEAF_WHATSAPP_CALLING.LIST_LOAD_ERROR'));
  } finally {
    isLoading.value = false;
  }
};

const statusLabel = status => {
  if (status === 'ringing') return t('LEAF_WHATSAPP_CALLING.STATUS_RINGING');
  if (status === 'connecting') {
    return t('LEAF_WHATSAPP_CALLING.STATUS_CONNECTING');
  }
  if (status === 'in_progress') {
    return t('LEAF_WHATSAPP_CALLING.STATUS_IN_PROGRESS');
  }
  if (status === 'transferring') {
    return t('LEAF_WHATSAPP_CALLING.STATUS_TRANSFERRING');
  }
  if (status === 'completed')
    return t('LEAF_WHATSAPP_CALLING.STATUS_COMPLETED');
  if (status === 'rejected') return t('LEAF_WHATSAPP_CALLING.STATUS_REJECTED');
  return t('LEAF_WHATSAPP_CALLING.STATUS_FAILED');
};

const directionLabel = direction =>
  direction === 'incoming'
    ? t('LEAF_WHATSAPP_CALLING.DIRECTION_INCOMING')
    : t('LEAF_WHATSAPP_CALLING.DIRECTION_OUTGOING');

const durationLabel = call => {
  if (!call.started_at || !call.ended_at) {
    return t('LEAF_WHATSAPP_CALLING.NO_DURATION');
  }
  const elapsedMs = new Date(call.ended_at) - new Date(call.started_at);
  const seconds = Math.max(0, Math.round(elapsedMs / 1000));
  const minutes = Math.floor(seconds / 60);
  const rest = seconds % 60;
  return `${minutes}:${String(rest).padStart(2, '0')}`;
};

const callDetails = call =>
  [
    directionLabel(call.direction),
    statusLabel(call.status),
    call.inbox_name,
    call.agent_name || t('LEAF_WHATSAPP_CALLING.NO_AGENT'),
    durationLabel(call),
  ].join(' · ');

const canListen = call => isAdmin.value && activeStatuses.includes(call.status);

const openConversation = call => {
  if (!call.conversation_display_id) return;
  router.push({
    name: 'inbox_conversation',
    params: { conversation_id: call.conversation_display_id },
  });
};

const listen = async call => {
  listeningId.value = call.id;
  try {
    const { data } = await WhatsappCallingAPI.supervise(call.id, 'listen');
    joinLeafWhatsappCall(data);
  } catch (error) {
    useAlert(t('LEAF_WHATSAPP_CALLING.SUPERVISE_FAILED'));
  } finally {
    listeningId.value = null;
  }
};

const onCallUpdated = () => {
  loadCalls();
};

onMounted(() => {
  emitter.on(LEAF_WHATSAPP_CALL_UPDATED, onCallUpdated);
  loadCalls();
});

onUnmounted(() => {
  emitter.off(LEAF_WHATSAPP_CALL_UPDATED, onCallUpdated);
});
</script>

<template>
  <section class="flex flex-col w-full h-full overflow-hidden bg-n-surface-1">
    <header class="shrink-0 px-6 pt-6 pb-4 border-b border-n-weak">
      <h1 class="text-xl font-medium text-n-slate-12">
        {{ t('LEAF_WHATSAPP_CALLING.LIST_TITLE') }}
      </h1>
      <p class="mt-1 mb-0 text-sm text-n-slate-11">
        {{ t('LEAF_WHATSAPP_CALLING.LIST_DESCRIPTION') }}
      </p>
    </header>
    <main class="flex-1 px-6 overflow-y-auto">
      <div v-if="isLoading" class="flex items-center justify-center py-16">
        <Spinner :size="24" />
      </div>
      <p
        v-else-if="!calls.length"
        class="py-16 mb-0 text-sm text-center text-n-slate-11"
      >
        {{ t('LEAF_WHATSAPP_CALLING.LIST_EMPTY') }}
      </p>
      <div v-else class="flex flex-col">
        <div
          v-for="call in calls"
          :key="call.id"
          class="flex flex-wrap items-center gap-3 py-3 border-b border-n-weak"
        >
          <div class="flex flex-col min-w-0 flex-1">
            <button
              type="button"
              class="mb-0 text-sm font-medium text-start text-n-slate-12"
              @click="openConversation(call)"
            >
              {{
                call.contact_name || t('LEAF_WHATSAPP_CALLING.UNKNOWN_CONTACT')
              }}
            </button>
            <p class="mb-0 text-xs text-n-slate-11">
              {{ callDetails(call) }}
            </p>
          </div>
          <Button
            v-if="canListen(call)"
            sm
            faded
            slate
            :label="t('LEAF_WHATSAPP_CALLING.LISTEN')"
            :is-loading="listeningId === call.id"
            @click="listen(call)"
          />
        </div>
      </div>
    </main>
  </section>
</template>
