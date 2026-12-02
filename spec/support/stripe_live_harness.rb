# frozen_string_literal: true

# Brings Community Engine's own spec harness (journey helpers, factories, seeds, hooks) and the Stripe gem's live helpers into this
# host app, so the walkthroughs the two gems established run here unchanged. Only when STRIPE_LIVE=1: the default suite loads none of it.
if ENV['STRIPE_LIVE'] == '1'
  # Stripe sends the buyer back to the platform's own address (www.example.com here). Chrome maps these names to the test server;
  # it must be set before CE's capybara support file reads it.
  ENV['CAPYBARA_HOST_SUFFIXES'] ||= 'test,localhost,example.com'
  ce_helper = BetterTogether::Engine.root.join('spec/rails_helper.rb')
  stripe_gem = Gem.loaded_specs.fetch('better_together-stripe').full_gem_path
  require 'webmock/rspec'
  WebMock.allow_net_connect!
  require 'better_together/billing/rspec'
  # CE's rails_helper boots its dummy app first; this host app is already booted, so everything but that line is run.
  source = File.read(ce_helper).sub(/^require File\.expand_path\('dummy\/config\/environment'.*$/, '')
  # The engine already registers its factories with FactoryBot, so CE's explicit load of them would define each twice.
  source = source.sub(%r{^Dir\[BetterTogether::Engine\.root\.join\('spec/factories/\*\*/\*\.rb'\)\]\.each \{ \|f\| require f \}$}, '')
  eval(source, TOPLEVEL_BINDING, ce_helper.to_s, 1) # rubocop:disable Security/Eval
  # This app takes its URL host from BetterTogether.base_url and the host platform's URL (BASE_URL, localhost:3000), so Stripe would
  # send the buyer back to an address the test browser cannot reach. Serve the test app on a fixed port and point both at it.
  Capybara.server_port = Integer(ENV.fetch('STRIPE_LIVE_PORT', 43_001))
  RSpec.configure do |config|
    config.around(:each, :stripe_live) do |example|
      saved = BetterTogether.base_url
      live_url = "http://www.example.com:#{Capybara.server_port}"
      BetterTogether.base_url = live_url
      hosts = BetterTogether::Platform.where(host: true).to_a
      originals = hosts.to_h { |platform| [platform.id, platform.host_url] }
      hosts.each { |platform| platform.update_columns(host_url: live_url) } # rubocop:disable Rails/SkipsModelValidations
      # The platform's primary domain is localhost, which return URLs use; the buyer is signed in on www.example.com.
      domains = BetterTogether::PlatformDomain.where(hostname: 'localhost').to_a
      domains.each { |domain| domain.update_columns(hostname: 'www.example.com') } # rubocop:disable Rails/SkipsModelValidations
      example.run
    ensure
      BetterTogether.base_url = saved
      domains&.each { |domain| BetterTogether::PlatformDomain.where(id: domain.id).update_all(hostname: 'localhost') } # rubocop:disable Rails/SkipsModelValidations
      originals&.each { |id, url| BetterTogether::Platform.where(id:).update_all(host_url: url) } # rubocop:disable Rails/SkipsModelValidations
    end
  end
  require File.join(stripe_gem, 'spec/support/stripe_live.rb')
  require File.join(stripe_gem, 'spec/support/stripe_journey.rb')
end
