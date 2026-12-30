# frozen_string_literal: true

# Account settings live in a JSON column. Add the custom dashboard script
# accessor without editing app/models/account.rb. to_prepare runs again on
# reload, so skip the call when the reader is already defined.
Rails.application.config.to_prepare do
  next if Account.method_defined?(:custom_dashboard_script)

  Account.store_accessor :settings, :custom_dashboard_script
end
