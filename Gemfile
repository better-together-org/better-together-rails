# frozen_string_literal: true

source 'https://rubygems.org'
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby '3.4.13'

gem 'asset_sync'
gem 'aws-sdk-s3', require: false

# Use the published version of better_together for production
gem 'better_together', '~> 0.11.0',
    github: 'better-together-org/community-engine-rails',
    ref: '3c1cdea44f0592f1247fb5098f2bd360b2fbbe65'

# Stripe card payments for CE billing (test mode on test.communityengine.app until launch)
gem 'better_together-stripe',
    github: 'better-together-org/better_together-stripe',
    ref: '62b1b7c7bb853a3c8140cd50dea0f94fa20bc247'

# better_together-stripe pins stripe 21; Pay 13.9 and later demand stripe 22 at boot
gem 'pay', '~> 13.4.4'

# Google Analytics 4, one measurement id per platform (replaces the inline GTAG_ID partial)
gem 'better_together-google-analytics',
    github: 'better-together-org/better_together-google-analytics',
    branch: 'main'

# Use the local development version of better_together
# gem 'better_together', path: '/community-engine'

# bcrypt for secure password handling
gem 'bcrypt', '~> 3.1.21'
# Bootsnap for faster boot times
gem 'bootsnap', '>= 1.7.0', require: false

gem 'fog-aws'

gem 'ostruct'

# Database adapter for PostgreSQL
gem 'pg', '>= 0.18', '< 2.0'
# Puma as the app server
gem 'puma', '~> 8.2'

# Pundit for authorization, custom fork for Better Together
gem 'pundit-resources', '~> 1.1.6', github: 'better-together-org/pundit-resources'

# Core Rails gem
gem 'rack-protection'
# Rack mini profiler for performance profiling
gem 'rack-mini-profiler'

gem 'rails', '~> 8.1.0'

# Redis for ActionCable and background jobs
# actioncable 8.1.4+ allows redis 6 (`< 7`); older 8.1.x capped it below 6.
# Sidekiq only needs redis-client >= 0.29.0.
gem 'redis', '~> 6.1'

gem 'connection_pool', '~> 3.0.2'
gem 'sidekiq', '~> 8.1.8'

# Error and performance monitoring with Sentry
gem 'opentelemetry-exporter-otlp', '~> 0.37.1'
gem 'opentelemetry-instrumentation-rails', '~> 0.42.0'
gem 'opentelemetry-instrumentation-sidekiq', '~> 0.29.1'
gem 'opentelemetry-sdk', '~> 1.14.0'
gem 'pyroscope', '~> 1.1'
gem 'sentry-rails'
gem 'sentry-ruby'
gem 'stackprof'

# Storext for easier json attributes, custom fork for Better Together
gem 'storext', github: 'better-together-org/storext'

# Uglifier for JavaScript compression
gem 'uglifier', '>= 1.3.0'

group :development, :test do
  # Better errors for enhanced error pages
  gem 'better_errors'
  # Binding of caller provides pry console at breakpoints
  gem 'binding_of_caller'
  # Debugger tool
  gem 'byebug', platforms: %i[mri mingw x64_mingw]
  # Faker for generating fake data
  gem 'faker'
  # FactoryBot for setting up test data
  gem 'factory_bot_rails'
  # Fuubar for fancy test progress bar
  gem 'fuubar'
  # Help with managing translation database
  gem 'i18n-tasks', '~> 1.2.1'
  # Pry for a powerful shell alternative to IRB
  gem 'pry'
  # RuboCop for static code analysis
  gem 'rubocop'
end

group :development do
  # Brakeman for static analysis security vulnerability scanning
  gem 'brakeman', require: false
  # Bundler audit for checking gem vulnerabilities
  gem 'bundler-audit', require: false
  # Facilitate I18n translation management
  gem 'easy_translate'
  gem 'i18n_generators'
  # Listen for file system changes
  gem 'listen', '>= 3.0.5', '< 3.11'
  # Readline implementation for Ruby
  gem 'rb-readline'
  # Spring for fast Rails actions via pre-loading
  gem 'spring'
  # Spring watcher for file changes
  gem 'spring-watcher-listen', '~> 2.1.0'
  # Tracing tool
  gem 'rbtrace'
  # Web-console for an interactive console on exception pages
  gem 'web-console', '>= 3.3.0'
end

group :test do
  # Community Engine's spec harness, which the Stripe live walkthroughs run inside (spec/support/stripe_live_harness.rb)
  gem 'axe-core-capybara'
  gem 'axe-core-rspec'
  gem 'axe-core-selenium'
  gem 'rails-controller-testing'
  gem 'test-prof', require: false
  gem 'webmock'
  # Capybara for integration testing
  gem 'capybara', '>= 2.15'
  gem 'capybara-screenshot'
  # Coveralls for test coverage reporting
  gem 'coveralls_reborn', require: false
  # Database cleaner for test database cleaning
  gem 'database_cleaner'
  gem 'database_cleaner-active_record'
  # # Easy installation and use of chromedriver to run system tests with Chrome
  # gem 'webdrivers'
  # RuboCop RSpec for RSpec-specific code analysis
  gem 'rubocop-capybara'
  gem 'rubocop-factory_bot'
  gem 'rubocop-rails'
  gem 'rubocop-rspec'
  gem 'rubocop-rspec_rails'
  # RSpec for unit testing
  gem 'rspec'
  gem 'rspec-rebound'
  # RSpec Rails integration
  gem 'rspec-rails'
  # Selenium WebDriver for browser automation
  gem 'selenium-webdriver'
  # Shoulda Callback Matchers for testing callbacks
  gem 'shoulda-callback-matchers'
  # Shoulda Matchers for simplifying model tests
  gem 'shoulda-matchers'
  # SimpleCov for test coverage analysis
  gem 'simplecov', require: false
end
