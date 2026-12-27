<script setup>
import { computed, onMounted, onUnmounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useMapGetter, useStore } from 'dashboard/composables/store';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { INBOX_TYPES } from 'dashboard/helper/inbox';
import { emitter } from 'shared/helpers/mitt';
import CallListItem from 'dashboard/components-next/Calls/CallListItem.vue';
import CallsFilterBar from 'dashboard/components-next/Calls/CallsFilterBar.vue';
import PaginationFooter from 'dashboard/components-next/pagination/PaginationFooter.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import WhatsappCallingAPI from 'custom/api/whatsappCalling';
import { LEAF_WHATSAPP_CALL_UPDATED, joinLeafWhatsappCall } from './cable';
import { mapLeafCallListItem } from './mapLeafCallListItem';

const RESULTS_PER_PAGE = 25;
const LISTEN_STATUSES = ['in_progress', 'transferring'];

const { t } = useI18n();
const route = useRoute();
const router = useRouter();
const store = useStore();
const { isAdmin } = useAdmin();

const inboxes = useMapGetter('inboxes/getInboxes');
const agents = useMapGetter('agents/getVerifiedAgents');

const isInitializing = ref(true);
const isFetching = ref(false);
const calls = ref([]);
const totalCount = ref(0);
const listeningId = ref(null);

const activity = ref(route.query.activity || null);
const assigneeId = ref(
  isAdmin.value ? Number(route.query.assignee_id) || null : null
);
const inboxId = ref(Number(route.query.inbox_id) || null);
const currentPage = ref(Number(route.query.page) || 1);

const whatsappInboxes = computed(() =>
  inboxes.value.filter(
    inbox => (inbox.channel_type || inbox.channelType) === INBOX_TYPES.WHATSAPP
  )
);

const rows = computed(() =>
  calls.value.map(call => ({
    raw: call,
    item: mapLeafCallListItem(call),
  }))
);

const syncFiltersToUrl = () => {
  router.replace({
    query: {
      ...(activity.value && { activity: activity.value }),
      ...(isAdmin.value &&
        assigneeId.value && { assignee_id: assigneeId.value }),
      ...(inboxId.value && { inbox_id: inboxId.value }),
      ...(currentPage.value > 1 && { page: currentPage.value }),
    },
  });
};

const fetchCalls = async () => {
  syncFiltersToUrl();
  isFetching.value = true;
  try {
    const { data } = await WhatsappCallingAPI.listCallHistory({
      page: currentPage.value,
      ...(activity.value ? { activity: activity.value } : {}),
      ...(assigneeId.value ? { agent_id: assigneeId.value } : {}),
      ...(inboxId.value ? { inbox_id: inboxId.value } : {}),
    });
    calls.value = data.payload || [];
    totalCount.value = data.meta?.count || 0;
  } catch (error) {
    calls.value = [];
    totalCount.value = 0;
    useAlert(t('LEAF_WHATSAPP_CALLING.LIST_LOAD_ERROR'));
  } finally {
    isFetching.value = false;
  }
};

watch([activity, assigneeId, inboxId], () => {
  currentPage.value = 1;
  fetchCalls();
});

const onPageChange = page => {
  currentPage.value = page;
  fetchCalls();
};

const canListen = call =>
  isAdmin.value && LISTEN_STATUSES.includes(call.status);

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
  fetchCalls();
};

onMounted(async () => {
  try {
    await store.dispatch('inboxes/get');
    if (isAdmin.value) store.dispatch('agents/get');
    await fetchCalls();
  } finally {
    isInitializing.value = false;
  }
  emitter.on(LEAF_WHATSAPP_CALL_UPDATED, onCallUpdated);
});

onUnmounted(() => {
  emitter.off(LEAF_WHATSAPP_CALL_UPDATED, onCallUpdated);
});
</script>

<template>
  <div
    v-if="isInitializing"
    class="flex items-center justify-center w-full h-full bg-n-surface-1"
  >
    <Spinner :size="24" />
  </div>
  <section
    v-else
    class="flex flex-col w-full h-full overflow-hidden bg-n-surface-1"
  >
    <header class="shrink-0">
      <div class="w-full px-6 pt-6">
        <h1 class="text-xl font-medium text-n-slate-12">
          {{ t('CALLS_PAGE.HEADER') }}
        </h1>
      </div>
      <CallsFilterBar
        v-model:activity="activity"
        v-model:assignee-id="assigneeId"
        v-model:inbox-id="inboxId"
        class="mt-5 pb-4 border-b border-n-weak mx-6"
        :total-count="isFetching ? null : totalCount"
        :agents="agents"
        :inboxes="whatsappInboxes"
        :show-assignee="isAdmin"
      />
    </header>
    <main class="flex-1 px-6 overflow-y-auto">
      <div class="w-full">
        <div v-if="isFetching" class="flex items-center justify-center py-16">
          <Spinner :size="24" />
        </div>
        <div
          v-else-if="!rows.length"
          class="flex items-center justify-center py-16"
        >
          <span class="text-base text-n-slate-11">
            {{ t('CALLS_PAGE.EMPTY_STATE') }}
          </span>
        </div>
        <template v-else>
          <div
            v-for="row in rows"
            :key="row.raw.id"
            class="flex items-center gap-2"
          >
            <div class="flex-1 min-w-0">
              <CallListItem :call="row.item" />
            </div>
            <Button
              v-if="canListen(row.raw)"
              v-tooltip.bottom="t('LEAF_WHATSAPP_CALLING.LISTEN')"
              sm
              faded
              slate
              class="shrink-0"
              icon="i-lucide-headphones"
              :aria-label="t('LEAF_WHATSAPP_CALLING.LISTEN')"
              :is-loading="listeningId === row.raw.id"
              @click="listen(row.raw)"
            />
          </div>
        </template>
      </div>
    </main>
    <footer v-if="rows.length" class="sticky bottom-0 shrink-0">
      <PaginationFooter
        :current-page="currentPage"
        :total-items="totalCount"
        :items-per-page="RESULTS_PER_PAGE"
        @update:current-page="onPageChange"
      />
    </footer>
  </section>
</template>
