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
  require File.join(stripe_gem, 'spec/support/stripe_live.rb')
  require File.join(stripe_gem, 'spec/support/stripe_journey.rb')
end
