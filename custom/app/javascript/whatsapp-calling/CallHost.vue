<script setup>
import { computed, onMounted, onUnmounted, ref, watch } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useMapGetter } from 'dashboard/composables/store';
import { frontendURL, conversationUrl } from 'dashboard/helper/URLHelper';
import { VOICE_CALL_DIRECTION } from 'dashboard/components-next/message/constants';
import { emitter } from 'shared/helpers/mitt';
import Button from 'dashboard/components-next/button/Button.vue';
import CallCard from 'dashboard/components-next/call/CallCard.vue';
import WhatsappCallingAPI from 'custom/api/whatsappCalling';
import { LEAF_WHATSAPP_CALL_JOIN, LEAF_WHATSAPP_CALL_UPDATED } from './cable';
import {
  connectLivekitRoom,
  disconnectLivekitRoom,
  setMicrophoneMuted,
} from './useLivekitRoom';

const RINGTONE_URL = '/audio/dashboard/ringtone.mp3';

const { t } = useI18n();
const route = useRoute();
const router = useRouter();
const currentUser = useMapGetter('getCurrentUser');
const incomingCall = ref(null);
const activeCall = ref(null);
const muted = ref(false);
const supervising = ref(false);
const transferAgents = ref([]);
const showTransfer = ref(false);
const now = ref(Date.now());
let durationTimer = null;
let joinInFlight = false;

const currentUserId = computed(() => currentUser.value?.id);

const isIncomingForMe = computed(() => {
  if (!incomingCall.value) return false;
  if (incomingCall.value.status === 'ringing') return true;
  return (
    incomingCall.value.status === 'transferring' &&
    incomingCall.value.transfer_to_agent_id === currentUserId.value
  );
});

const visibleCall = computed(() => activeCall.value || incomingCall.value);

const cardState = computed(() => {
  if (activeCall.value) return VOICE_CALL_DIRECTION.ONGOING;
  if (incomingCall.value?.direction === 'outgoing') {
    return VOICE_CALL_DIRECTION.OUTGOING;
  }
  return VOICE_CALL_DIRECTION.INCOMING;
});

const callInfo = computed(() => {
  const call = visibleCall.value;
  const contact = call?.contact || {};
  return {
    contactName: call?.contact_name || contact.name || '',
    phoneNumber: contact.phone_number || '',
    location: call?.inbox_name || contact.phone_number || '',
    hasLocation: false,
    countryFlag: '',
    avatar: contact.avatar || '',
  };
});

const cardCall = computed(() => {
  const call = visibleCall.value;
  if (!call) return null;
  return {
    callSid: String(call.id),
    provider: 'whatsapp',
    conversationId: call.conversation_display_id,
    status: call.status,
    onHold: false,
  };
});

const formattedDuration = computed(() => {
  const startedAt = activeCall.value?.started_at;
  if (!startedAt) return '';
  const total = Math.max(
    0,
    Math.floor((now.value - new Date(startedAt).getTime()) / 1000)
  );
  const minutes = Math.floor(total / 60);
  const seconds = total % 60;
  return `${minutes.toString().padStart(2, '0')}:${seconds
    .toString()
    .padStart(2, '0')}`;
});

const ringtone = new Audio(RINGTONE_URL);
ringtone.loop = true;
ringtone.volume = 1;

const stopRingtone = () => {
  ringtone.pause();
  ringtone.currentTime = 0;
};

const leaveCallUi = async () => {
  incomingCall.value = null;
  activeCall.value = null;
  supervising.value = false;
  showTransfer.value = false;
  muted.value = false;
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
  supervising.value = data.call?.agent_id !== currentUserId.value;
  activeCall.value = data.call;
  incomingCall.value = null;

  try {
    const connected = await connectLivekitRoom({
      url: data.livekit_url,
      token: data.token,
      publish: data.can_publish,
    });
    if (!connected) return;
    if (data.can_publish && !connected.microphonePublished) {
      muted.value = true;
      useAlert(t('LEAF_WHATSAPP_CALLING.MICROPHONE_UNAVAILABLE'));
    }
  } catch (error) {
    await leaveCallUi();
    useAlert(t('LEAF_WHATSAPP_CALLING.MEDIA_FAILED'));
  }
};

const acceptIncoming = async () => {
  const call = incomingCall.value;
  if (!call || joinInFlight) return;

  joinInFlight = true;
  try {
    const request =
      call.status === 'transferring'
        ? WhatsappCallingAPI.acceptTransfer(call.id)
        : WhatsappCallingAPI.accept(call.id);
    const { data } = await request;
    await joinRoom(data);
  } catch (error) {
    useAlert(t('LEAF_WHATSAPP_CALLING.ACCEPT_FAILED'));
  } finally {
    joinInFlight = false;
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
  const nextMuted = !muted.value;
  try {
    await setMicrophoneMuted(nextMuted);
    muted.value = nextMuted;
  } catch (error) {
    muted.value = true;
    useAlert(t('LEAF_WHATSAPP_CALLING.MICROPHONE_UNAVAILABLE'));
  }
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

const goToConversation = call => {
  const conversationId =
    call?.conversation_display_id || visibleCall.value?.conversation_display_id;
  const accountId = route.params.accountId;
  if (!conversationId || !accountId) return;
  router.push({
    path: frontendURL(conversationUrl({ accountId, id: conversationId })),
  });
};

const onCallUpdated = payload => {
  applyCall(payload);
};

const onJoinRequested = async data => {
  if (joinInFlight) return;

  joinInFlight = true;
  try {
    await joinRoom(data);
  } finally {
    joinInFlight = false;
  }
};

const loadOpenCalls = async () => {
  const response = await WhatsappCallingAPI.listCalls().catch(() => null);
  (response?.data || []).forEach(call => {
    applyCall(call);
  });
};

watch(
  () =>
    isIncomingForMe.value &&
    incomingCall.value?.direction !== 'outgoing' &&
    !activeCall.value,
  shouldRing => {
    if (shouldRing) {
      ringtone.play().catch(() => {});
    } else {
      stopRingtone();
    }
  },
  { immediate: true }
);

watch(
  () => Boolean(activeCall.value),
  isActive => {
    if (durationTimer) {
      clearInterval(durationTimer);
      durationTimer = null;
    }
    if (!isActive) return;
    now.value = Date.now();
    durationTimer = setInterval(() => {
      now.value = Date.now();
    }, 1000);
  }
);

onMounted(() => {
  emitter.on(LEAF_WHATSAPP_CALL_UPDATED, onCallUpdated);
  emitter.on(LEAF_WHATSAPP_CALL_JOIN, onJoinRequested);
  loadOpenCalls();
});

onUnmounted(() => {
  emitter.off(LEAF_WHATSAPP_CALL_UPDATED, onCallUpdated);
  emitter.off(LEAF_WHATSAPP_CALL_JOIN, onJoinRequested);
  stopRingtone();
  if (durationTimer) clearInterval(durationTimer);
  disconnectLivekitRoom();
});
</script>

<template>
  <div>
    <div
      v-if="visibleCall"
      class="fixed z-50 flex flex-col gap-3 ltr:right-4 rtl:left-4 bottom-4 w-[400px]"
    >
      <CallCard
        :call="cardCall"
        :state="cardState"
        :call-info="callInfo"
        :duration="formattedDuration"
        :is-muted="muted"
        :show-mute="Boolean(activeCall) && !supervising"
        @accept="acceptIncoming"
        @reject="rejectIncoming"
        @dismiss="rejectIncoming"
        @end="hangup"
        @toggle-mute="toggleMute"
        @go-to-conversation="goToConversation(visibleCall)"
      />
      <div
        v-if="activeCall && !supervising"
        class="flex flex-col gap-2 p-3 rounded-xl bg-n-solid-2 outline outline-1 outline-n-container"
      >
        <Button
          sm
          faded
          slate
          :label="t('LEAF_WHATSAPP_CALLING.TRANSFER')"
          @click="openTransfer"
        />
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
      </div>
    </div>
  </div>
</template>
