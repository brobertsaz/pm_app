require_relative 'boot'

require 'rails'
# Pick the frameworks you want:
require 'active_model/railtie'
require 'active_job/railtie'
require 'active_record/railtie'
require 'active_storage/engine'
require 'action_controller/railtie'
require 'action_mailer/railtie'
require 'action_view/railtie'
require 'action_cable/engine'
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module PmApp
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    config.active_storage.variant_processor = :disabled # pictures are shown as they were uploaded

    # Jobs wait in the app's own database and run inside the web server (config/puma.rb), so there is nothing else to start
    config.active_job.queue_adapter = :solid_queue
    config.solid_queue.preserve_finished_jobs = false # they hold what was texted

    # Where links in texts lead. Without a domain there is no address that works from a phone.
    config.x.url = ENV['DOMAIN'].presence&.then { |domain| "https://#{domain}" }

    # Someone's own install (the Dockerfile sets it): no public page, and the first visitor makes the first account
    config.x.self_hosted = ENV['SELF_HOSTED'].present?

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Settings in config/environments/* take precedence over those specified here.
    # Application configuration can go into files in config/initializers
    # -- all .rb files in that directory are automatically loaded after loading
    # the framework and any gems in your application.

    config.generators do |generate|
      generate.helper false
      generate.assets false
      generate.view_specs false
      generate.jbuilder false
      generate.test_framework :rspec
    end

    # Don't generate system test files.
    config.generators.system_tests = nil
  end
end
