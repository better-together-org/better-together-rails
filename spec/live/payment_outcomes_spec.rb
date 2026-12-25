# frozen_string_literal: true

require 'rails_helper'

return unless ENV['STRIPE_LIVE'] == '1' # live Stripe test-account walks; see spec/support/stripe_live_harness.rb

# The other things that can happen on Stripe's page, against a Stripe TEST account: a card that is declined, backing out, a card
# that needs a 3-D Secure challenge (completed and failed), and a payment the buyer later disputes.
#   bin/dc-run bash -c 'STRIPE_LIVE=1 bundle exec rspec spec/live/payment_outcomes_spec.rb'
RSpec.describe 'Payment outcomes on Stripe hosted Checkout', :js, :no_auth, :skip_host_setup, :stripe_live, retry: 0, type: :feature do
  include_context 'with a live stripe buyer'

  it 'leaves the order unpaid when the card is declined, and Stripe keeps the buyer on its page to try again' do
    order = go_to_stripe
    pay_on_hosted_checkout(card: :declined)
    in_any_frame { expect(page).to have_text(/declined/i, wait: 30) }
    live_shot('hosted_checkout_declined')
    expect(page).to have_current_path(/checkout\.stripe\.com/, url: true)
    deliver_stripe_events
    expect(order.reload.status).to eq('awaiting_payment')
  end

  it 'returns an unpaid order with a way to pay again when the buyer backs out on Stripe' do
    order = go_to_stripe
    expect(page).to have_current_path(/checkout\.stripe\.com/, url: true, wait: 60)
    find('[data-testid=business-link]', wait: 30).click
    expect(page).to have_current_path(%r{/billing/orders/#{order.id}}, wait: 60)
    expect(page).to have_css('#billing-order-pay-btn')
    live_shot('order_after_cancel_on_stripe')
    expect(order.reload.status).to eq('awaiting_payment')
  end

  it 'settles after a 3-D Secure challenge is completed' do
    order = go_to_stripe
    pay_on_hosted_checkout(card: :three_d_secure)
    complete_three_d_secure(outcome: :complete)
    expect(page).to have_current_path(%r{/billing/orders/#{order.id}}, wait: 90)
    deliver_stripe_events
    wait_for_status(order, 'paid')
  end

  it 'leaves the order unpaid when the 3-D Secure challenge is failed' do
    order = go_to_stripe
    pay_on_hosted_checkout(card: :three_d_secure)
    complete_three_d_secure(outcome: :fail)
    in_any_frame { expect(page).to have_text(/authenticat|unable|failed/i, wait: 30) }
    deliver_stripe_events
    expect(order.reload.status).to eq('awaiting_payment')
  end

  it 'keeps a disputed payment paid and only alerts, because the answer to a dispute is the steward\'s at Stripe' do
    order = go_to_stripe
    pay_on_hosted_checkout(card: :dispute)
    expect(page).to have_current_path(%r{/billing/orders/#{order.id}}, wait: 90)
    deliver_stripe_events
    wait_for_status(order, 'paid')
    # Stripe opens the dispute a few seconds after the charge.
    disputes = []
    Timeout.timeout(90) do
      loop do
        disputes = StripeLive.events_since(started_at, types: ['charge.dispute'])
        break if disputes.any?

        sleep 3
      end
    end
    deliver_stripe_events(types: ['charge.dispute'])
    expect(disputes.map(&:type)).to include('charge.dispute.created')
    expect(order.reload.status).to eq('paid')
  end
end
