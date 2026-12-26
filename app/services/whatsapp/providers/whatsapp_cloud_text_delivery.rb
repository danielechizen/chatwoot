# A raw URL in a text message opens Safari on iOS. When content_attributes include
# whatsapp_cta_url, send Meta an interactive cta_url button so the link opens in
# WhatsApp's in-app browser. Attachments, templates, and input_select never reach this class.
class Whatsapp::Providers::WhatsappCloudTextDelivery < Whatsapp::Providers::BaseService
  # Meta rejects a CTA label longer than this. Truncate instead of failing the send.
  CTA_URL_DISPLAY_TEXT_LIMIT = 20
  DEFAULT_CTA_URL_DISPLAY_TEXT = 'Abrir'.freeze

  def perform(phone_number, message)
    parameters = cta_url_parameters(message)
    if message.content_type == 'text' && parameters
      send_cta_url_message(phone_number, message, parameters)
    else
      send_text_message(phone_number, message)
    end
  end

  private

  def send_text_message(phone_number, message)
    response = HTTParty.post(
      "#{phone_id_path}/messages",
      headers: api_headers,
      body: {
        messaging_product: 'whatsapp',
        context: whatsapp_reply_context(message),
        **recipient_params(phone_number), **messaging_account_params,
        text: { body: message.outgoing_content },
        type: 'text'
      }.to_json
    )

    process_response(response, message)
  end

  def send_cta_url_message(phone_number, message, parameters)
    response = HTTParty.post(
      "#{phone_id_path}/messages",
      headers: api_headers,
      body: cta_url_request_body(phone_number, message, parameters).to_json
    )

    process_response(response, message)
  end

  def cta_url_request_body(phone_number, message, parameters)
    {
      messaging_product: 'whatsapp',
      recipient_type: 'individual',
      **recipient_params(phone_number).except(:recipient_type), **messaging_account_params,
      type: 'interactive',
      interactive: {
        type: 'cta_url',
        body: { text: message.outgoing_content },
        action: {
          name: 'cta_url',
          parameters: parameters
        }
      }
    }
  end

  def cta_url_parameters(message)
    cta = whatsapp_cta_url(message)
    return if cta.blank?

    url = cta[:url].to_s.strip
    return unless http_url?(url)

    { display_text: cta_url_display_text(cta[:display_text]), url: url }
  end

  def whatsapp_cta_url(message)
    attributes = message.content_attributes
    cta = attributes['whatsapp_cta_url'] || attributes[:whatsapp_cta_url]
    cta.with_indifferent_access if cta.is_a?(Hash)
  end

  def cta_url_display_text(value)
    text = value.to_s.strip
    text = DEFAULT_CTA_URL_DISPLAY_TEXT if text.blank?

    text.truncate(CTA_URL_DISPLAY_TEXT_LIMIT, omission: '')
  end

  def http_url?(url)
    uri = URI.parse(url)
    uri.is_a?(URI::HTTP) && uri.host.present?
  rescue URI::InvalidURIError
    false
  end

  def whatsapp_reply_context(message)
    reply_to = message.content_attributes[:in_reply_to_external_id]
    return nil if reply_to.blank?

    { message_id: reply_to }
  end

  def api_headers
    { 'Authorization' => "Bearer #{whatsapp_channel.provider_config['api_key']}", 'Content-Type' => 'application/json' }
  end

  def phone_id_path(version = 'v13.0')
    "#{api_base_path}/#{version}/#{whatsapp_channel.provider_config['phone_number_id']}"
  end

  def api_base_path
    ENV.fetch('WHATSAPP_CLOUD_BASE_URL', 'https://graph.facebook.com')
  end

  def error_message(response)
    # https://developers.facebook.com/docs/whatsapp/cloud-api/support/error-codes/#sample-response
    response.parsed_response.dig('error', 'message') if response.parsed_response.is_a?(Hash)
  end
end
