class Rustdesk::ConnectUrl
  WEB_CLIENT_URL = 'https://rustdesk.com/web/'.freeze

  def initialize(setting, remote_id, password)
    @setting = setting
    @remote_id = remote_id
    @password = password
  end

  def to_s
    @setting.web_client? ? web_url : local_url
  end

  private

  def local_url
    "rustdesk://connection/new/#{target}"
  end

  def web_url
    "#{WEB_CLIENT_URL}#/#{target}"
  end

  def target
    query = URI.encode_www_form(key: @setting.public_key, password: @password)
    "#{@remote_id}@#{@setting.hbbs_host}?#{query}"
  end
end
