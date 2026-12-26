class Leaf::WhatsappCalling::CallFinisher
  def initialize(setting)
    @setting = setting
  end

  def finish(call, status)
    Leaf::WhatsappCalling::Recorder.new(@setting).stop(call)
    call.update!(status: status, ended_at: Time.current, transfer_to_agent_id: nil)
    Leaf::WhatsappCalling::Broadcaster.call_updated(call)
    Leaf::WhatsappCalling::PublishRecordingJob.perform_later(call.id)
  end
end
