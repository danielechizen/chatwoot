class Rustdesk::ClientConfig
  def initialize(setting)
    @setting = setting
  end

  def plaintext
    "host=#{@setting.hbbs_host},key=#{@setting.public_key},relay=#{@setting.hbbs_host},"
  end

  def encoded
    json = {
      host: @setting.hbbs_host,
      relay: @setting.hbbs_host,
      api: '',
      key: @setting.public_key
    }.to_json
    Base64.urlsafe_encode64(json, padding: false).reverse
  end
end
