class Leaf::WhatsappCalling::LivekitClient
  TOKEN_TTL = 2.hours

  def initialize(setting)
    @setting = setting
  end

  def participant_token(room_name:, identity:, name:, can_publish:, hidden: false)
    grants = {
      roomJoin: true,
      room: room_name,
      canSubscribe: true,
      canPublish: can_publish,
      canPublishData: false,
      hidden: hidden
    }
    encode_token(identity, name, grants)
  end

  def start_audio_recording(room_name, filepath)
    body = {
      room_name: room_name,
      template: { audio_only: true },
      outputs: [{ file: { file_type: 'OGG', filepath: filepath } }]
    }
    response = twirp('StartEgress', body, record_token(room_name))
    return unless response&.success?

    response.parsed_response['egress_id'] || response.parsed_response['egressId']
  end

  def stop_recording(egress_id)
    return if egress_id.blank?

    twirp('StopEgress', { egress_id: egress_id }, record_token('*'))
  end

  def egress_file_path(egress_id)
    return if egress_id.blank?

    response = twirp('ListEgress', { egress_id: egress_id }, record_token('*'))
    return unless response&.success?

    file_from_egress(response.parsed_response)
  end

  private

  def file_from_egress(payload)
    items = payload['items'] || []
    info = items.first || {}
    file = info['file'] || Array(info['file_results']).first || {}
    file['filename'].presence || file['location'].presence
  end

  def encode_token(identity, name, grants)
    now = Time.now.to_i
    payload = {
      iss: @setting.livekit_api_key,
      sub: identity,
      name: name,
      nbf: now,
      exp: now + TOKEN_TTL.to_i,
      video: grants
    }
    JWT.encode(payload, @setting.livekit_api_secret, 'HS256')
  end

  def record_token(room_name)
    now = Time.now.to_i
    payload = {
      iss: @setting.livekit_api_key,
      sub: 'leaf-whatsapp-calling',
      nbf: now,
      exp: now + 10.minutes.to_i,
      video: { roomRecord: true, roomAdmin: true, room: room_name }
    }
    JWT.encode(payload, @setting.livekit_api_secret, 'HS256')
  end

  def twirp(method, body, token)
    HTTParty.post(
      "#{http_base}/twirp/livekit.Egress/#{method}",
      headers: {
        'Authorization' => "Bearer #{token}",
        'Content-Type' => 'application/json'
      },
      body: body.to_json
    )
  rescue StandardError => e
    Rails.logger.error("[LEAF CALL] LiveKit #{method} failed: #{e.message}")
    nil
  end

  def http_base
    @setting.livekit_api_url.to_s.sub(%r{\Awss://}, 'https://').sub(%r{\Aws://}, 'http://').delete_suffix('/')
  end
end
