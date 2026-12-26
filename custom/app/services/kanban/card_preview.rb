module Kanban::CardPreview
  CHANNEL_LABELS = {
    'Channel::WebWidget' => 'Website',
    'Channel::Whatsapp' => 'WhatsApp',
    'Channel::TwilioSms' => 'SMS',
    'Channel::Sms' => 'SMS',
    'Channel::Email' => 'Email',
    'Channel::Api' => 'API',
    'Channel::Telegram' => 'Telegram',
    'Channel::Line' => 'Line',
    'Channel::FacebookPage' => 'Facebook',
    'Channel::Instagram' => 'Instagram',
    'Channel::TwitterProfile' => 'Twitter',
    'Channel::Tiktok' => 'TikTok'
  }.freeze
  PREVIEW_LIMIT = 80

  module_function

  def preview_map(conversations)
    ids = conversations.map(&:id).uniq
    return {} if ids.empty?

    Message.where(conversation_id: ids).chat.reorder(:created_at).each_with_object({}) do |message, previews|
      previews[message.conversation_id] =
        message.content.to_s.squish.truncate(PREVIEW_LIMIT)
    end
  end

  def conversation_preview(conversation, previews, task)
    return task.description.to_s.squish.truncate(PREVIEW_LIMIT) if conversation.blank?

    previews[conversation.id].presence || task.description.to_s.squish.truncate(PREVIEW_LIMIT)
  end

  def channel_label(inbox)
    return if inbox.blank?

    CHANNEL_LABELS[inbox.channel_type] || inbox.name
  end
end
