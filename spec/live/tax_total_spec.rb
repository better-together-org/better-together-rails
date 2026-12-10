# frozen_string_literal: true

require 'rails_helper'

return unless ENV['STRIPE_LIVE'] == '1' # live Stripe test-account walks; see spec/support/stripe_live_harness.rb

# Core works out the tax and the gem hands it to Stripe as its own line, so Stripe must charge exactly the order total.
# Run with: bin/dc-run bash -c 'STRIPE_LIVE=1 bundle exec rspec spec/live/tax_total_spec.rb'
RSpec.describe 'Tax on a Stripe order', :js, :no_auth, :skip_host_setup, :stripe_live, retry: 0, type: :feature do
  include_context 'with a live stripe buyer'
  include_context 'with quebec tax'

  def stripe_session(order)
    reference = order.payments.where(processor: 'stripe').last.processor_session_reference
    StripeLive.client.v1.checkout.sessions.retrieve(reference, { expand: ['line_items'] })
  end

  it 'asks Stripe for exactly the order total, with the tax as its own line' do
    order = go_to_stripe(state: 'Quebec')
    order.reload
    expect(order.added_tax_cents).to be_positive

    session = stripe_session(order)
    expect(session.amount_total).to eq(order.total_cents)
    tax_line = session.line_items.data.find { |line| line.description == I18n.t('better_together.billing.stripe.tax_line') }
    expect(tax_line.amount_total).to eq(order.added_tax_cents)

    pay_on_hosted_checkout(shot: false)
    expect(page).to have_current_path(%r{/billing/orders/#{order.id}}, wait: 90)
    deliver_stripe_events
    wait_for_status(order, 'paid')
    expect(order.payments.where(processor: 'stripe').last.amount_cents).to eq(order.total_cents)
  end
end
