class Rustdesk::ConnectUrl
  def initialize(setting, remote_id, password)
    @setting = setting
    @remote_id = remote_id
    @password = password
  end

  def to_s
    query = URI.encode_www_form(key: @setting.public_key, password: @password)
    "rustdesk://connection/new/#{@remote_id}@#{@setting.hbbs_host}?#{query}"
  end
end
