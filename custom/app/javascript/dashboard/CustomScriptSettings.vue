<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useStore } from 'dashboard/composables/store';
import { useAlert } from 'dashboard/composables';
import NextButton from 'dashboard/components-next/button/Button.vue';

const { t } = useI18n();
const store = useStore();
const scriptCode = ref('');
const isSaving = ref(false);

const currentAccount = computed(() => {
  const accountId = store.getters.getCurrentAccountId;
  return store.getters['accounts/getAccount'](accountId) || {};
});

watch(
  currentAccount,
  account => {
    scriptCode.value = account?.settings?.custom_dashboard_script || '';
  },
  { immediate: true, deep: true }
);

const saveScript = async () => {
  isSaving.value = true;
  try {
    await store.dispatch('accounts/update', {
      custom_dashboard_script: scriptCode.value,
    });
    useAlert(t('GENERAL_SETTINGS.CUSTOM_DASHBOARD_SCRIPT.SUCCESS'));
  } catch {
    useAlert(t('GENERAL_SETTINGS.CUSTOM_DASHBOARD_SCRIPT.ERROR'));
  } finally {
    isSaving.value = false;
  }
};
</script>

<template>
  <section class="grid grid-cols-1 pt-8 pb-8 gap-5 border-t border-n-weak">
    <header>
      <h4 class="text-heading-2 text-n-slate-12">
        {{ t('GENERAL_SETTINGS.CUSTOM_DASHBOARD_SCRIPT.TITLE') }}
      </h4>
      <p class="text-n-slate-11 text-body-main mt-2">
        {{ t('GENERAL_SETTINGS.CUSTOM_DASHBOARD_SCRIPT.NOTE') }}
      </p>
    </header>
    <textarea
      v-model="scriptCode"
      rows="8"
      class="font-mono w-full rounded-lg border border-n-weak bg-n-solid-1 px-3 py-2 text-sm text-n-slate-12"
    />
    <div>
      <NextButton
        blue
        :is-loading="isSaving"
        :label="t('GENERAL_SETTINGS.CUSTOM_DASHBOARD_SCRIPT.SUBMIT')"
        @click="saveScript"
      />
    </div>
  </section>
</template>
