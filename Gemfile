source 'https://rubygems.org'
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby '4.0.10'

# Bundle edge Rails instead: gem 'rails', github: 'rails/rails'
gem 'rails', '~> 8.1.4'
# Use postgresql as the database for Active Record
gem 'pg', '~> 1.5'
# Use Puma as the app server
gem 'puma', '~> 8.0'
# Asset pipeline
gem 'propshaft'
# Board downloads
gem 'rubyzip', '~> 3.1', require: 'zip'
# Background jobs, kept in PostgreSQL
gem 'solid_queue', '~> 1.7'
# Modern JavaScript bundling with esbuild
gem 'jsbundling-rails'
# CSS bundling
gem 'cssbundling-rails'
# Use ActiveModel has_secure_password
# gem 'bcrypt', '~> 3.1.7'

# Use ActiveStorage variant
# gem 'mini_magick', '~> 4.8'

# Use Capistrano for deployment
# gem 'capistrano-rails', group: :development

# Reduces boot times through caching; required in config/boot.rb
gem 'bootsnap', require: false

# Authentication
gem 'devise', '~> 5.0'

# HAML templating
gem 'haml-rails', '~> 3.1'

group :development, :test do
  # Debugging
  gem 'debug', platforms: %i[mri mingw x64_mingw]
  gem 'rspec-rails', '~> 8.0'
  # Security checks: our own code, and gems with known holes
  gem 'brakeman', require: false
  gem 'bundler-audit', require: false
  # Ruby style and common mistakes
  gem 'rubocop', require: false
  gem 'rubocop-performance', require: false
  gem 'rubocop-rails', require: false
end

group :development do
  # Access an interactive console on exception pages or by calling 'console' anywhere in the code.
  gem 'listen', '~> 3.8'
  gem 'web-console'
end

group :test do
  gem 'capybara'
  gem 'selenium-webdriver'
  gem 'simplecov', require: false
end

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem 'tzinfo-data', platforms: %i[mingw mswin x64_mingw jruby]

# Lets people's AI tools read their boards
gem 'mcp', '~> 1.15'
