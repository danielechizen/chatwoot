class Leaf::WhatsappCalling::GraphClient
  API_VERSION_FALLBACK = 'v22.0'.freeze

  def initialize(channel)
    @channel = channel
  end

  def enable_calling!
    post_settings(
      calling: {
        status: 'ENABLED',
        sip: { status: 'DISABLED' }
      }
    )
  end

  def call_permission(user_wa_id)
    response = HTTParty.get(
      "#{phone_path}/call_permissions",
      headers: api_headers,
      query: { user_wa_id: user_wa_id }
    )
    return unless response.success?

    response.parsed_response
  end

  def send_permission_request(recipient, body_text)
    response = HTTParty.post(
      "#{phone_path}/messages",
      headers: api_headers,
      body: permission_request_body(recipient, body_text)
    )
    response.success? ? response.parsed_response : nil
  end

  def pre_accept(call_id, sdp_answer)
    call_action(call_id, 'pre_accept', sdp_answer)
  end

  def accept(call_id, sdp_answer)
    call_action(call_id, 'accept', sdp_answer)
  end

  def reject(call_id)
    call_action(call_id, 'reject')
  end

  def terminate(call_id)
    call_action(call_id, 'terminate')
  end

  def initiate(recipient, sdp_offer)
    response = HTTParty.post(
      "#{phone_path}/calls",
      headers: api_headers,
      body: {
        messaging_product: 'whatsapp',
        to: recipient,
        action: 'connect',
        session: { sdp_type: 'offer', sdp: sdp_offer }
      }.to_json
    )
    return unless response.success?

    response.parsed_response
  end

  private

  def call_action(call_id, action, sdp_answer = nil)
    body = { messaging_product: 'whatsapp', call_id: call_id, action: action }
    body[:session] = { sdp_type: 'answer', sdp: sdp_answer } if sdp_answer.present?
    response = HTTParty.post("#{phone_path}/calls", headers: api_headers, body: body.to_json)
    response.success?
  end

  def post_settings(payload)
    response = HTTParty.post("#{phone_path}/settings", headers: api_headers, body: payload.to_json)
    response.success?
  end

  def permission_request_body(recipient, body_text)
    {
      messaging_product: 'whatsapp',
      recipient_type: 'individual',
      to: recipient,
      type: 'interactive',
      interactive: {
        type: 'call_permission_request',
        action: { name: 'call_permission_request' },
        body: { text: body_text }
      }
    }.to_json
  end

  def phone_path
    base = ENV.fetch('WHATSAPP_CLOUD_BASE_URL', 'https://graph.facebook.com')
    version = GlobalConfigService.load('WHATSAPP_API_VERSION', API_VERSION_FALLBACK)
    "#{base}/#{version}/#{@channel.provider_config['phone_number_id']}"
  end

  def api_headers
    {
      'Authorization' => "Bearer #{@channel.provider_config['api_key']}",
      'Content-Type' => 'application/json'
    }
  end
end
