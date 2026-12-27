<script setup>
import { computed, onMounted, onUnmounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useMapGetter } from 'dashboard/composables/store';
import { emitter } from 'shared/helpers/mitt';
import Button from 'dashboard/components-next/button/Button.vue';
import WhatsappCallingAPI from 'custom/api/whatsappCalling';
import { LEAF_WHATSAPP_CALL_JOIN, LEAF_WHATSAPP_CALL_UPDATED } from './cable';
import {
  connectLivekitRoom,
  disconnectLivekitRoom,
  setMicrophoneMuted,
} from './useLivekitRoom';

const { t } = useI18n();
const { isAdmin } = useAdmin();
const currentUser = useMapGetter('getCurrentUser');
const incomingCall = ref(null);
const activeCall = ref(null);
const muted = ref(false);
const supervising = ref(false);
const transferAgents = ref([]);
const showTransfer = ref(false);

const currentUserId = computed(() => currentUser.value?.id);

const isIncomingForMe = computed(() => {
  if (!incomingCall.value) return false;
  if (incomingCall.value.status === 'ringing') return true;
  return (
    incomingCall.value.status === 'transferring' &&
    incomingCall.value.transfer_to_agent_id === currentUserId.value
  );
});

const canSupervise = computed(
  () =>
    isAdmin.value &&
    activeCall.value &&
    ['in_progress', 'transferring'].includes(activeCall.value.status)
);

const leaveCallUi = async () => {
  incomingCall.value = null;
  activeCall.value = null;
  supervising.value = false;
  showTransfer.value = false;
  await disconnectLivekitRoom();
};

const applyCall = async payload => {
  if (!payload?.id) return;
  if (['completed', 'rejected', 'failed'].includes(payload.status)) {
    if (
      activeCall.value?.id === payload.id ||
      incomingCall.value?.id === payload.id
    ) {
      await leaveCallUi();
    }
    return;
  }

  if (payload.status === 'ringing' || payload.status === 'transferring') {
    incomingCall.value = payload;
  }

  if (activeCall.value?.id !== payload.id) return;

  const stillOnCall =
    supervising.value ||
    payload.agent_id === currentUserId.value ||
    payload.transfer_to_agent_id === currentUserId.value;
  if (!stillOnCall) {
    await leaveCallUi();
    return;
  }

  activeCall.value = payload;
};

const joinRoom = async data => {
  try {
    await connectLivekitRoom({
      url: data.livekit_url,
      token: data.token,
      publish: data.can_publish,
    });
    supervising.value = data.call?.agent_id !== currentUserId.value;
    activeCall.value = data.call;
    incomingCall.value = null;
  } catch (error) {
    await disconnectLivekitRoom();
    useAlert(t('LEAF_WHATSAPP_CALLING.MEDIA_FAILED'));
  }
};

const acceptIncoming = async () => {
  try {
    const request =
      incomingCall.value.status === 'transferring'
        ? WhatsappCallingAPI.acceptTransfer(incomingCall.value.id)
        : WhatsappCallingAPI.accept(incomingCall.value.id);
    const { data } = await request;
    await joinRoom(data);
  } catch (error) {
    useAlert(t('LEAF_WHATSAPP_CALLING.ACCEPT_FAILED'));
  }
};

const rejectIncoming = async () => {
  try {
    await WhatsappCallingAPI.reject(incomingCall.value.id);
    incomingCall.value = null;
  } catch (error) {
    useAlert(t('LEAF_WHATSAPP_CALLING.REJECT_FAILED'));
  }
};

const hangup = async () => {
  if (!activeCall.value) return;
  try {
    if (supervising.value) {
      await leaveCallUi();
      return;
    }
    await WhatsappCallingAPI.hangup(activeCall.value.id);
  } catch (error) {
    useAlert(t('LEAF_WHATSAPP_CALLING.HANGUP_FAILED'));
  } finally {
    if (!supervising.value) {
      await leaveCallUi();
    }
  }
};

const toggleMute = async () => {
  muted.value = !muted.value;
  await setMicrophoneMuted(muted.value);
};

const openTransfer = async () => {
  const inboxId = activeCall.value?.inbox_id;
  if (!inboxId) return;
  const { data } = await WhatsappCallingAPI.inboxMembers(inboxId);
  const members = data.payload || data || [];
  transferAgents.value = members.filter(
    agent => agent.id !== currentUserId.value
  );
  showTransfer.value = true;
};

const transferTo = async agentId => {
  try {
    await WhatsappCallingAPI.transfer(activeCall.value.id, agentId);
    showTransfer.value = false;
    useAlert(t('LEAF_WHATSAPP_CALLING.TRANSFER_SENT'));
  } catch (error) {
    useAlert(t('LEAF_WHATSAPP_CALLING.TRANSFER_FAILED'));
  }
};

const supervise = async mode => {
  const call = activeCall.value || incomingCall.value;
  if (!call) return;
  try {
    const { data } = await WhatsappCallingAPI.supervise(call.id, mode);
    await joinRoom(data);
  } catch (error) {
    useAlert(t('LEAF_WHATSAPP_CALLING.SUPERVISE_FAILED'));
  }
};

const onCallUpdated = payload => {
  applyCall(payload);
};

const onJoinRequested = data => {
  joinRoom(data);
};

const loadOpenCalls = async () => {
  const response = await WhatsappCallingAPI.listCalls().catch(() => null);
  (response?.data || []).forEach(call => {
    applyCall(call);
  });
};

onMounted(() => {
  emitter.on(LEAF_WHATSAPP_CALL_UPDATED, onCallUpdated);
  emitter.on(LEAF_WHATSAPP_CALL_JOIN, onJoinRequested);
  loadOpenCalls();
});

onUnmounted(() => {
  emitter.off(LEAF_WHATSAPP_CALL_UPDATED, onCallUpdated);
  emitter.off(LEAF_WHATSAPP_CALL_JOIN, onJoinRequested);
  disconnectLivekitRoom();
});
</script>

<template>
  <div>
    <div
      v-if="isIncomingForMe"
      class="fixed z-50 flex flex-col gap-3 p-4 rounded-xl shadow-lg bg-n-solid-2 outline outline-1 outline-n-container ltr:right-4 rtl:left-4 bottom-4 w-80"
    >
      <p class="mb-0 text-sm font-medium text-n-slate-12">
        {{ t('LEAF_WHATSAPP_CALLING.INCOMING_TITLE') }}
      </p>
      <p class="mb-0 text-sm text-n-slate-11">
        {{ incomingCall.contact_name }}
      </p>
      <div class="flex gap-2">
        <Button
          sm
          :label="t('LEAF_WHATSAPP_CALLING.ACCEPT')"
          @click="acceptIncoming"
        />
        <Button
          v-if="incomingCall.status === 'ringing'"
          sm
          faded
          slate
          :label="t('LEAF_WHATSAPP_CALLING.REJECT')"
          @click="rejectIncoming"
        />
      </div>
    </div>

    <div
      v-if="activeCall"
      class="fixed z-50 flex flex-col gap-3 p-4 rounded-xl shadow-lg bg-n-solid-2 outline outline-1 outline-n-container ltr:right-4 rtl:left-4 bottom-4 w-80"
    >
      <p class="mb-0 text-sm font-medium text-n-slate-12">
        {{ t('LEAF_WHATSAPP_CALLING.IN_PROGRESS') }}
      </p>
      <div class="flex flex-wrap gap-2">
        <Button
          v-if="!supervising"
          sm
          faded
          slate
          :label="
            muted
              ? t('LEAF_WHATSAPP_CALLING.UNMUTE')
              : t('LEAF_WHATSAPP_CALLING.MUTE')
          "
          @click="toggleMute"
        />
        <Button
          v-if="!supervising"
          sm
          faded
          slate
          :label="t('LEAF_WHATSAPP_CALLING.TRANSFER')"
          @click="openTransfer"
        />
        <Button
          sm
          :label="
            supervising
              ? t('LEAF_WHATSAPP_CALLING.LEAVE')
              : t('LEAF_WHATSAPP_CALLING.HANGUP')
          "
          @click="hangup"
        />
      </div>
      <div v-if="showTransfer" class="flex flex-col gap-1">
        <button
          v-for="agent in transferAgents"
          :key="agent.id"
          type="button"
          class="px-2 py-1 text-sm text-start text-n-slate-12 hover:bg-n-alpha-2"
          @click="transferTo(agent.id)"
        >
          {{ agent.name }}
        </button>
      </div>
      <div v-if="canSupervise && !supervising" class="flex gap-2">
        <Button
          v-tooltip.bottom="t('LEAF_WHATSAPP_CALLING.LISTEN')"
          sm
          faded
          slate
          icon="i-lucide-headphones"
          :aria-label="t('LEAF_WHATSAPP_CALLING.LISTEN')"
          @click="supervise('listen')"
        />
        <Button
          v-tooltip.bottom="t('LEAF_WHATSAPP_CALLING.JOIN')"
          sm
          faded
          slate
          icon="i-lucide-phone-call"
          :aria-label="t('LEAF_WHATSAPP_CALLING.JOIN')"
          @click="supervise('join')"
        />
      </div>
    </div>
  </div>
</template>
