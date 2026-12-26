class Kanban::Enabled
  APP_ID = 'kanban'.freeze

  def self.call(account)
    return false if account.blank?

    account.hooks.exists?(app_id: APP_ID, status: :enabled)
  end
end
