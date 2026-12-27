class Leaf::WhatsappCalling::Recorder
  def initialize(setting)
    @setting = setting
  end

  def start(call)
    inbox_flag = LeafWhatsappCallingInbox.find_by(inbox_id: call.inbox_id)
    return unless inbox_flag&.recording_enabled?
    return if call.egress_id.present?

    filepath = File.join(@setting.recording_directory, "#{call.room_name}.ogg")
    egress_id = livekit.start_audio_recording(call.room_name, filepath)
    call.update!(egress_id: egress_id, recording_path: filepath) if egress_id.present?
  end

  def stop(call)
    livekit.stop_recording(call.egress_id)
  end

  private

  def livekit
    @livekit ||= Leaf::WhatsappCalling::LivekitClient.new(@setting)
  end
end
