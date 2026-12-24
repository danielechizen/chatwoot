export const shouldShowConversationThread = ({
  routeName,
  isWidgetOpen,
  messageCount,
}) => routeName === 'home' && isWidgetOpen && messageCount > 0;
