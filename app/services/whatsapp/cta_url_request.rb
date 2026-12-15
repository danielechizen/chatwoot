# Official Cloud API interactive CTA URL button.
# https://developers.facebook.com/docs/whatsapp/cloud-api/messages/interactive-cta-url-messages
class Whatsapp::CtaUrlRequest
  def self.build(message)
    raw = message.content_attributes['whatsapp_cta_url']
    return unless raw.is_a?(Hash)

    cta_url = raw.with_indifferent_access
    return if cta_url['display_text'].blank? || cta_url['url'].blank?

    new(message, cta_url)
  end

  def initialize(message, cta_url)
    @message = message
    @cta_url = cta_url
  end

  def post(url:, headers:, recipient:)
    HTTParty.post(url, headers: headers, body: payload(recipient).to_json)
  end

  private

  def payload(recipient)
    {
      messaging_product: 'whatsapp',
      **recipient,
      type: 'interactive',
      interactive: interactive_body
    }
  end

  def interactive_body
    {
      type: 'cta_url',
      body: { text: @message.outgoing_content },
      action: {
        name: 'cta_url',
        parameters: {
          display_text: @cta_url['display_text'],
          # Copied as stored so a fragment such as #cw_redirect=<token>&cw_open=1 stays literal.
          url: @cta_url['url']
        }
      }
    }
  end
end
