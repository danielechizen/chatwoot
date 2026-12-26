import { emitter } from 'shared/helpers/mitt';

export const LEAF_WHATSAPP_CALL_UPDATED = 'LEAF_WHATSAPP_CALL_UPDATED';
export const LEAF_WHATSAPP_CALL_JOIN = 'LEAF_WHATSAPP_CALL_JOIN';

export const onLeafWhatsappCallUpdated = data => {
  emitter.emit(LEAF_WHATSAPP_CALL_UPDATED, data);
};

export const joinLeafWhatsappCall = data => {
  emitter.emit(LEAF_WHATSAPP_CALL_JOIN, data);
};
