# Text send for the official WhatsApp Cloud API, including an interactive CTA URL
# when content_attributes.whatsapp_cta_url has both display_text and url.
class Whatsapp::CloudOutgoingMessage
  def initialize(url:, headers:, recipient:, reply_context:)
    @url = url
    @headers = headers
    @recipient = recipient
    @reply_context = reply_context
  end

  def deliver(message)
    cta_request = Whatsapp::CtaUrlRequest.build(message)
    return cta_request.post(url: @url, headers: @headers, recipient: @recipient) if cta_request

    post_text(message)
  end

  private

  def post_text(message)
    HTTParty.post(
      @url,
      headers: @headers,
      body: {
        messaging_product: 'whatsapp',
        context: @reply_context,
        **@recipient,
        text: { body: message.outgoing_content },
        type: 'text'
      }.to_json
    )
  end
end
