import { flushPromises, mount } from '@vue/test-utils';
import RustdeskAPI from 'dashboard/api/rustdesk';
import RustdeskRemoteAccessButton from '../RustdeskRemoteAccessButton.vue';

vi.mock('dashboard/api/rustdesk', () => ({
  default: {
    getSettings: vi.fn(),
    createSession: vi.fn(),
  },
}));

vi.mock('dashboard/composables', () => ({
  useAlert: vi.fn(),
}));

const dispatch = vi.fn();
vi.mock('dashboard/composables/store', () => ({
  useStore: () => ({ dispatch }),
}));

const DialogStub = {
  name: 'Dialog',
  template:
    '<form data-testid="rustdesk-dialog" @submit.prevent="$emit(\'confirm\')"><slot /></form>',
  methods: {
    open() {},
    close() {},
  },
};

const mountButton = () =>
  mount(RustdeskRemoteAccessButton, {
    props: { chat: { id: 7 } },
    global: {
      stubs: {
        Dialog: DialogStub,
      },
    },
  });

describe('RustdeskRemoteAccessButton', () => {
  beforeEach(() => {
    RustdeskAPI.getSettings.mockResolvedValue({ data: { configured: true } });
    RustdeskAPI.createSession.mockResolvedValue({
      data: { session: { remote_id: '123456789' } },
    });
  });

  it('starts a session with the remote ID and password from the operator', async () => {
    const wrapper = mountButton();
    await wrapper.find('button').trigger('click');
    await flushPromises();

    const inputs = wrapper.findAll('input');
    await inputs[0].setValue('123456789');
    await inputs[1].setValue('one-time-secret');
    await wrapper.find('[data-testid="rustdesk-dialog"]').trigger('submit');
    await flushPromises();

    expect(RustdeskAPI.createSession).toHaveBeenCalledWith(
      7,
      '123456789',
      'one-time-secret'
    );
    expect(dispatch).toHaveBeenCalledWith('syncActiveConversationMessages', {
      conversationId: 7,
    });
  });
});
