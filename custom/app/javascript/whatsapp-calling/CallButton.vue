<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import Button from 'dashboard/components-next/button/Button.vue';
import WhatsappCallingAPI from 'custom/api/whatsappCalling';
import { joinLeafWhatsappCall } from './cable';

const props = defineProps({
  chat: {
    type: Object,
    default: () => ({}),
  },
});

const { t } = useI18n();
const { isAdmin } = useAdmin();
const enabled = ref(false);
const starting = ref(false);
const openCalls = ref([]);

const isWhatsappCloud = computed(() => Boolean(props.chat?.inbox_id));

const loadStatus = async () => {
  if (!props.chat?.inbox_id) {
    enabled.value = false;
    return;
  }
  try {
    const { data } = await WhatsappCallingAPI.inboxStatus(props.chat.inbox_id);
    enabled.value = data.enabled === true;
    if (enabled.value) {
      const calls = await WhatsappCallingAPI.listCalls(props.chat.id);
      openCalls.value = calls.data || [];
    }
  } catch (error) {
    enabled.value = false;
  }
};

const startCall = async () => {
  starting.value = true;
  try {
    const { data } = await WhatsappCallingAPI.startCall(props.chat.id);
    joinLeafWhatsappCall(data);
  } catch (error) {
    const code = error?.response?.data?.error;
    if (code === 'permission_required') {
      useAlert(t('LEAF_WHATSAPP_CALLING.PERMISSION_REQUESTED'));
    } else if (code === 'permission_pending') {
      useAlert(t('LEAF_WHATSAPP_CALLING.PERMISSION_PENDING'));
    } else if (code === 'permission_request_failed') {
      useAlert(t('LEAF_WHATSAPP_CALLING.PERMISSION_REQUEST_FAILED'));
    } else if (code === 'permission_check_failed') {
      useAlert(t('LEAF_WHATSAPP_CALLING.PERMISSION_CHECK_FAILED'));
    } else {
      useAlert(t('LEAF_WHATSAPP_CALLING.START_FAILED'));
    }
  } finally {
    starting.value = false;
  }
};

const superviseOpenCall = async mode => {
  const call = openCalls.value.find(item =>
    ['in_progress', 'transferring'].includes(item.status)
  );
  if (!call) {
    useAlert(t('LEAF_WHATSAPP_CALLING.NO_ACTIVE_CALL'));
    return;
  }
  try {
    const { data } = await WhatsappCallingAPI.supervise(call.id, mode);
    joinLeafWhatsappCall(data);
  } catch (error) {
    useAlert(t('LEAF_WHATSAPP_CALLING.SUPERVISE_FAILED'));
  }
};

onMounted(loadStatus);
watch(() => props.chat?.id, loadStatus);
</script>

<template>
  <div>
    <div v-if="enabled && isWhatsappCloud" class="flex items-center gap-2">
      <Button
        v-tooltip.bottom="t('LEAF_WHATSAPP_CALLING.CALL')"
        icon="i-lucide-phone"
        slate
        faded
        sm
        :label="t('LEAF_WHATSAPP_CALLING.CALL')"
        :is-loading="starting"
        class="hidden md:inline-flex"
        @click="startCall"
      />
      <Button
        v-if="isAdmin"
        v-tooltip.bottom="t('LEAF_WHATSAPP_CALLING.LISTEN')"
        icon="i-lucide-headphones"
        slate
        faded
        sm
        class="hidden md:inline-flex"
        :aria-label="t('LEAF_WHATSAPP_CALLING.LISTEN')"
        @click="superviseOpenCall('listen')"
      />
      <Button
        v-if="isAdmin"
        v-tooltip.bottom="t('LEAF_WHATSAPP_CALLING.JOIN')"
        icon="i-lucide-phone-call"
        slate
        faded
        sm
        class="hidden md:inline-flex"
        :aria-label="t('LEAF_WHATSAPP_CALLING.JOIN')"
        @click="superviseOpenCall('join')"
      />
    </div>
  </div>
</template>
