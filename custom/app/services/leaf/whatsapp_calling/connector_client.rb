class Leaf::WhatsappCalling::ConnectorClient
  def initialize(setting)
    @setting = setting
  end

  def prepare_inbound(call_id:, room_name:, sdp_offer:)
    post('/v1/calls/inbound', call_id: call_id, room_name: room_name, sdp_offer: sdp_offer)
  end

  def prepare_outbound(room_name:)
    post('/v1/calls/outbound', room_name: room_name)
  end

  def bind_call(session_id, call_id)
    post("/v1/calls/#{session_id}/bind", call_id: call_id)
  end

  def apply_answer(call_id, sdp_answer)
    post("/v1/calls/#{call_id}/answer", sdp_answer: sdp_answer)
  end

  def connect_media(call_id)
    post("/v1/calls/#{call_id}/media", {})
  end

  def announce(call_id)
    post("/v1/calls/#{call_id}/announce", {})
  end

  def hangup(call_id)
    delete("/v1/calls/#{call_id}")
  end

  private

  def post(path, body)
    response = HTTParty.post(
      "#{base}#{path}",
      headers: headers,
      body: body.to_json
    )
    return unless response.success?

    response.parsed_response
  rescue StandardError => e
    Rails.logger.error("[LEAF CALL] connector POST #{path} failed: #{e.message}")
    nil
  end

  def delete(path)
    HTTParty.delete("#{base}#{path}", headers: headers)
  rescue StandardError => e
    Rails.logger.error("[LEAF CALL] connector DELETE #{path} failed: #{e.message}")
    nil
  end

  def base
    @setting.connector_url.to_s.delete_suffix('/')
  end

  def headers
    {
      'Authorization' => "Bearer #{@setting.connector_token}",
      'Content-Type' => 'application/json'
    }
  end
end
