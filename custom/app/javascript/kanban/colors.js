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
