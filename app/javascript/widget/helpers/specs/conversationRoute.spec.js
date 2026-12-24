import { shouldShowConversationThread } from '../conversationRoute';

describe('#shouldShowConversationThread', () => {
  it('opens the thread when the widget is open on home and messages are loaded', () => {
    expect(
      shouldShowConversationThread({
        routeName: 'home',
        isWidgetOpen: true,
        messageCount: 2,
      })
    ).toBe(true);
  });

  it('stays on home when the widget opened before messages finished loading', () => {
    expect(
      shouldShowConversationThread({
        routeName: 'home',
        isWidgetOpen: true,
        messageCount: 0,
      })
    ).toBe(false);
  });

  it('does not open the thread while the widget is closed', () => {
    expect(
      shouldShowConversationThread({
        routeName: 'home',
        isWidgetOpen: false,
        messageCount: 2,
      })
    ).toBe(false);
  });

  it('does not leave unread, campaign, or conversation routes', () => {
    expect(
      shouldShowConversationThread({
        routeName: 'unread-messages',
        isWidgetOpen: true,
        messageCount: 2,
      })
    ).toBe(false);
    expect(
      shouldShowConversationThread({
        routeName: 'campaigns',
        isWidgetOpen: true,
        messageCount: 2,
      })
    ).toBe(false);
    expect(
      shouldShowConversationThread({
        routeName: 'messages',
        isWidgetOpen: true,
        messageCount: 2,
      })
    ).toBe(false);
  });
});
