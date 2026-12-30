# Empty namespace required at boot. ChatwootApp.extensions includes "custom"
# when this directory exists, and prepend_mod_with looks up Custom::SomeClass.
# Leaf code stays under Leaf::. A missing constant is skipped once Custom exists.
module Custom
end

# custom/config/initializers is not an autoload path. Require the custom
# dashboard script initializer here so it loads with this boot file.
custom_script_initializer = File.expand_path('custom/config/initializers/custom_script.rb', File.expand_path('../..', __dir__))
require custom_script_initializer if File.exist?(custom_script_initializer)
