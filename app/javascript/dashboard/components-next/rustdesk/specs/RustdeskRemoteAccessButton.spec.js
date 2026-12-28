import { flushPromises, mount } from '@vue/test-utils';
import RustdeskAPI from 'dashboard/api/rustdesk';
import RustdeskRemoteAccessButton from '../RustdeskRemoteAccessButton.vue';

vi.mock('dashboard/api/rustdesk', () => ({
  default: {
    getSettings: vi.fn(),
    createSession: vi.fn(),
    sendClientSetup: vi.fn(),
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
    RustdeskAPI.getSettings.mockResolvedValue({
      data: { configured: true, enabled: true, open_mode: 'local' },
    });
    RustdeskAPI.createSession.mockResolvedValue({
      data: {
        session: {
          remote_id: '123456789',
          open_mode: 'local',
          connect_url:
            'rustdesk://connection/new/123456789@rustdesk.example.com?key=public-key-value&password=one-time-secret',
        },
      },
    });
  });

  it('hides the remote access button when the setting is off', async () => {
    RustdeskAPI.getSettings.mockResolvedValue({
      data: { configured: true, enabled: false, open_mode: 'local' },
    });
    const wrapper = mountButton();
    await flushPromises();

    expect(wrapper.text()).not.toContain('CONVERSATION.HEADER.RUSTDESK.BUTTON');
    expect(
      wrapper
        .findAll('button')
        .some(button =>
          button.text().includes('CONVERSATION.HEADER.RUSTDESK.BUTTON')
        )
    ).toBe(false);
  });

  it('starts a session and shows the connect screen for the subscriber computer', async () => {
    const wrapper = mountButton();
    await flushPromises();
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
    expect(wrapper.text()).toContain('CONVERSATION.HEADER.RUSTDESK.COPY_ID');

    await wrapper.find('[data-testid="rustdesk-dialog"]').trigger('submit');
    await flushPromises();

    expect(document.querySelector('iframe')?.getAttribute('src')).toContain(
      'rustdesk://connection/new/123456789'
    );
    document.querySelector('iframe')?.remove();
  });

  it('opens the RustDesk web client in a new tab', async () => {
    RustdeskAPI.getSettings.mockResolvedValue({
      data: { configured: true, enabled: true, open_mode: 'web' },
    });
    RustdeskAPI.createSession.mockResolvedValue({
      data: {
        session: {
          remote_id: '123456789',
          open_mode: 'web',
          connect_url:
            'https://rustdesk.com/web/#/123456789@rustdesk.example.com?key=public-key-value&password=one-time-secret',
        },
      },
    });
    const open = vi.spyOn(window, 'open').mockImplementation(() => null);
    const wrapper = mountButton();
    await flushPromises();
    await wrapper.find('button').trigger('click');
    await flushPromises();

    const inputs = wrapper.findAll('input');
    await inputs[0].setValue('123456789');
    await inputs[1].setValue('one-time-secret');
    await wrapper.find('[data-testid="rustdesk-dialog"]').trigger('submit');
    await flushPromises();
    await wrapper.find('[data-testid="rustdesk-dialog"]').trigger('submit');
    await flushPromises();

    expect(open).toHaveBeenCalledWith(
      'https://rustdesk.com/web/#/123456789@rustdesk.example.com?key=public-key-value&password=one-time-secret',
      '_blank',
      'noopener,noreferrer'
    );
    open.mockRestore();
  });

  it('sends the generated client setup link to the subscriber', async () => {
    RustdeskAPI.sendClientSetup.mockResolvedValue({
      data: { setup_url: 'https://app.example.com/rustdesk/setup/token' },
    });
    const wrapper = mountButton();
    await flushPromises();
    await wrapper.find('button').trigger('click');
    await flushPromises();

    const setupButton = wrapper
      .findAll('button')
      .find(button =>
        button.text().includes('CONVERSATION.HEADER.RUSTDESK.SEND_SETUP')
      );
    await setupButton.trigger('click');
    await flushPromises();

    expect(RustdeskAPI.sendClientSetup).toHaveBeenCalledWith(7);
    expect(dispatch).toHaveBeenCalledWith('syncActiveConversationMessages', {
      conversationId: 7,
    });
  });
});
