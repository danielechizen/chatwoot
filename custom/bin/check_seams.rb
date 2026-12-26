root = File.expand_path('../..', __dir__)

checks = [
  ['config/application.rb', 'custom/lib/custom.rb'],
  ['config/application.rb', 'custom/app/models'],
  ['config/application.rb', 'custom/config/initializers/branding.rb'],
  ['config/initializers/01_inject_enterprise_edition_module.rb', 'respond_to?(:const_defined?)'],
  ['config/routes.rb', 'leaf'],
  ['config/routes.rb', 'resources :redirect_tokens, only: [:create]'],
  ['config/routes.rb', 'resource :redirect_token, only: [:create]'],
  ['config/routes.rb', 'namespace :rustdesk'],
  ['app/javascript/dashboard/components/widgets/conversation/ConversationHeader.vue', 'RustdeskRemoteAccessButton'],
  ['app/javascript/dashboard/routes/dashboard/settings/settings.routes.js', 'rustdesk.routes'],
  ['app/javascript/dashboard/components-next/sidebar/Sidebar.vue', 'rustdesk_settings_index'],
  ['config/initializers/cors.rb', '/api/v1/widget/redirect_token'],
  ['config/integration/apps.yml', 'leaf_admin'],
  ['app/javascript/dashboard/composables/useUISettings.js', 'leaf_customer'],
  ['app/javascript/dashboard/routes/dashboard/conversation/ContactPanel.vue', 'leaf_customer'],
  ['app/javascript/entrypoints/sdk.js', 'redirectToken: redirect.token'],
  ['app/javascript/sdk/IFrameHelper.js', 'resolveWidgetRedirect'],
  ['app/javascript/sdk/redirectToken.js', '/api/v1/widget/redirect_token'],
  ['app/presenters/conversations/event_data_presenter.rb', 'redirect_origin_display_id'],
  ['app/views/widgets/show.html.erb', 'disableBranding: true'],
  ['app/javascript/widget/App.vue', 'shouldShowConversationThread'],
  ['app/javascript/widget/helpers/conversationRoute.js', 'shouldShowConversationThread'],
  ['app/services/whatsapp/providers/whatsapp_cloud_service.rb', 'WhatsappCloudTextDelivery'],
  ['app/services/whatsapp/providers/whatsapp_cloud_text_delivery.rb', 'whatsapp_cta_url'],
  ['app/services/whatsapp/providers/whatsapp_cloud_text_delivery.rb', 'messaging_account_params'],
  ['app/helpers/super_admin/features.yml', "ChatwootApp.enterprise? && ChatwootHub.pricing_plan != 'community'"],
  ['public/brand-assets/leaf/logo.png', 'PNG'],
  ['public/brand-assets/leaf/favicon.png', 'PNG'],
  ['custom/app/services/custom/branding.rb', 'INSTALLATION_NAME'],
  ['custom/app/services/custom/branding.rb', '/brand-assets/leaf/favicon.png'],
  ['app/views/layouts/vueapp.html.erb', "['FAVICON']"],
  ['enterprise/app/services/internal/reconcile_plan_config_service.rb', 'premium_config_reset_required?'],
  ['custom/config/initializers/branding.rb', 'def premium_config_reset_required?'],
  ['custom/config/initializers/branding.rb', "File.basename($PROGRAM_NAME) == 'rake' && ARGV.any? { |arg| arg.include?('assets:precompile') }"]
]

failed = false

checks.each do |path, snippet|
  contents = File.exist?(File.join(root, path)) ? File.read(File.join(root, path)) : ''
  next if contents.include?(snippet)

  puts "#{path} #{snippet}"
  failed = true
end

exit 1 if failed
