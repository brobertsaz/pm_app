require 'simplecov'
SimpleCov.start('rails') { enable_coverage :branch }

ENV['RAILS_ENV'] ||= 'test'
require_relative '../config/environment'
abort('The Rails environment is running in production mode!') if Rails.env.production?
require 'rspec/rails'
Dir[File.expand_path('support/**/*.rb', __dir__)].each { |file| require file }

ActiveRecord::Migration.maintain_test_schema!

RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.infer_spec_type_from_file_location!
  config.include Devise::Test::IntegrationHelpers, type: :request
  config.include Devise::Test::IntegrationHelpers, type: :system
  config.include ActiveSupport::Testing::TimeHelpers
  config.include ActiveJob::TestHelper
  config.include FakeTwilio
  config.before { Rails.cache.clear } # or one example's tries count towards the next one's limit
  # Devise registers its session format with the routes, which load lazily
  config.before(:suite) { Rails.application.reload_routes_unless_loaded }
end
