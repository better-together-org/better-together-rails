# frozen_string_literal: true

require 'rails_helper'

return unless ENV['STRIPE_LIVE'] == '1' # live Stripe test-account walks; see spec/support/stripe_live_harness.rb

# The gem's hosted-checkout walkthrough, run in this host app against Stripe's TEST account:
#   STRIPE_LIVE=1 bin/dc-run bundle exec rspec spec/live
RSpec.describe 'Paying on Stripe hosted Checkout', :js, :no_auth, :skip_host_setup, :stripe_live, retry: 0, type: :feature do
  include_context 'with a live stripe buyer'

  it 'takes a buyer to Stripe, pays by card, and comes back to a paid order' do
    order = go_to_stripe
    pay_on_hosted_checkout(card: :ok, shot: false)
    expect(page).to have_current_path(%r{/billing/orders/#{order.id}}, wait: 90)
    deliver_stripe_events
    wait_for_status(order, 'paid')
  end
end
