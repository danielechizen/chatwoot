export const KANBAN_STEP_COLORS = [
  { value: '#2781F6', barClass: 'bg-n-blue-9', swatchClass: 'bg-n-blue-9' },
  { value: '#12A594', barClass: 'bg-n-teal-9', swatchClass: 'bg-n-teal-9' },
  { value: '#FFC53D', barClass: 'bg-n-amber-9', swatchClass: 'bg-n-amber-9' },
  { value: '#E5484D', barClass: 'bg-n-ruby-9', swatchClass: 'bg-n-ruby-9' },
  { value: '#8E4EC6', barClass: 'bg-n-iris-9', swatchClass: 'bg-n-iris-9' },
  { value: '#30A46C', barClass: 'bg-n-teal-10', swatchClass: 'bg-n-teal-10' },
];

export const stepColorClasses = color => {
  const match = KANBAN_STEP_COLORS.find(
    item => item.value.toLowerCase() === String(color || '').toLowerCase()
  );
  return match || KANBAN_STEP_COLORS[0];
};

export const nextStepColor = index =>
  KANBAN_STEP_COLORS[index % KANBAN_STEP_COLORS.length].value;

const DEFAULT_CHANNEL_DOT_CLASS = 'bg-n-slate-9';

export const CHANNEL_DOT_CLASSES = {
  WhatsApp: 'bg-n-teal-9',
  Group: 'bg-n-teal-9',
  Instagram: 'bg-n-ruby-9',
  Website: 'bg-n-blue-9',
  Email: 'bg-n-amber-9',
  Facebook: 'bg-n-blue-9',
  Telegram: 'bg-n-blue-9',
  Twitter: 'bg-n-blue-9',
  TikTok: 'bg-n-slate-9',
  SMS: 'bg-n-amber-9',
  API: 'bg-n-slate-9',
  Line: 'bg-n-teal-9',
};

export const channelDotClass = channel =>
  CHANNEL_DOT_CLASSES[channel] || DEFAULT_CHANNEL_DOT_CLASS;
