class Leaf::WhatsappCalling::PublishRecordingJob < ApplicationJob
  class RecordingNotReady < StandardError; end

  queue_as :low

  retry_on StandardError, wait: 5.seconds, attempts: 5
  retry_on RecordingNotReady, wait: 5.seconds, attempts: 8 do |job, _error|
    call = LeafWhatsappCall.find_by(id: job.arguments.first)
    next if call.blank?

    I18n.with_locale(call.account.locale) { job.send(:write_failure_note, call) }
  end

  def perform(call_id)
    call = LeafWhatsappCall.find_by(id: call_id)
    return if call.blank?

    I18n.with_locale(call.account.locale) { publish(call) }
  end

  private

  def publish(call)
    setting = LeafWhatsappCallingSetting.find_by(account_id: call.account_id)
    path = recording_path(call, setting)
    if path.present? && File.exist?(path)
      attach_recording(call, path)
    elsif recording_expected?(call)
      raise RecordingNotReady, "recording for call #{call.id} is not ready"
    elsif unanswered?(call)
      create_caption_message(call)
    else
      write_failure_note(call)
    end
  end

  def recording_path(call, setting)
    return call.recording_path if call.recording_path.present? && File.exist?(call.recording_path)
    return if setting.blank?

    listed = Leaf::WhatsappCalling::LivekitClient.new(setting).egress_file_path(call.egress_id)
    return listed if listed.present? && File.exist?(listed)

    fallback = File.join(setting.recording_directory.to_s, "#{call.room_name}.ogg")
    File.exist?(fallback) ? fallback : nil
  end

  def recording_expected?(call)
    call.egress_id.present? || call.recording_path.present?
  end

  def unanswered?(call)
    call.started_at.blank?
  end

  def attach_recording(call, path)
    message = create_caption_message(call)
    File.open(path) do |file|
      message.attachments.create!(
        account_id: call.account_id,
        file_type: :audio,
        file: { io: file, filename: File.basename(path), content_type: 'audio/ogg' }
      )
    end
  end

  def write_failure_note(call)
    create_caption_message(call)
    call.conversation.messages.create!(
      account_id: call.account_id,
      inbox_id: call.inbox_id,
      message_type: :outgoing,
      private: true,
      content: I18n.t('leaf_whatsapp_calling.recording_failed')
    )
  end

  def create_caption_message(call)
    call.conversation.messages.create!(
      account_id: call.account_id,
      inbox_id: call.inbox_id,
      message_type: call.incoming? ? :incoming : :outgoing,
      content: caption_for(call)
    )
  end

  def caption_for(call)
    return I18n.t('leaf_whatsapp_calling.missed_caption', direction: direction_text(call)) if unanswered?(call)

    I18n.t(
      'leaf_whatsapp_calling.recording_caption',
      direction: direction_text(call),
      duration: duration_text(call),
      agent: call.agent&.name.presence || I18n.t('leaf_whatsapp_calling.unknown_agent')
    )
  end

  def direction_text(call)
    I18n.t("leaf_whatsapp_calling.direction.#{call.direction}")
  end

  def duration_text(call)
    return '0s' if call.started_at.blank? || call.ended_at.blank?

    seconds = (call.ended_at - call.started_at).to_i
    "#{seconds}s"
  end
end
