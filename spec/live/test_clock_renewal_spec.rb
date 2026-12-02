# frozen_string_literal: true

require 'rails_helper'

return unless ENV['STRIPE_LIVE'] == '1' # live Stripe test-account walks; see spec/support/stripe_live_harness.rb

# A subscription renews on Stripe's own schedule, which a test clock lets us run in seconds: the buyer subscribes through
# hosted Checkout, the clock is moved past the next period, and the invoice events Stripe really produced are replayed
# signed into the app. Run with:
#   bin/dc-run bash -c 'STRIPE_LIVE=1 bundle exec rspec spec/live/test_clock_renewal_spec.rb'
RSpec.describe 'A Stripe subscription renewing on a test clock', :js, :no_auth, :skip_host_setup, :stripe_live, retry: 0, type: :feature do
  include_context 'with a live stripe buyer'

  let(:stripe) { StripeLive.client }
  let(:clock) { stripe.v1.test_helpers.test_clocks.create({ frozen_time: Time.zone.now.to_i, name: "renewal #{SecureRandom.hex(3)}" }) }
  let(:customer) { stripe.v1.customers.create({ test_clock: clock.id, email: 'dev-buyer@example.test', name: 'Dev Buyer' }) }

  after { stripe.v1.test_helpers.test_clocks.delete(clock.id) }

  def subscribe_with(card)
    order = go_to_stripe(stripe_customer: customer.id)
    pay_on_hosted_checkout(card:, email: nil, shot: false)
    expect(page).to have_current_path(%r{/billing/orders/#{order.id}}, wait: 90)
    deliver_stripe_events
    wait_for_status(order, 'paid')
    BetterTogether::Billing::Order.find(order.id).pay_subscription
  end

  # Checkout charges at once, so a card that fails later has to be swapped in after the first payment, as a real card would expire.
  def break_the_card(subscription)
    card = stripe.v1.payment_methods.attach('pm_card_chargeCustomerFail', { customer: customer.id })
    stripe.v1.subscriptions.update(subscription.processor_id, { default_payment_method: card.id })
  end

  # Moves Stripe's clock a little over a month on and waits for it to finish making the renewal invoice.
  def run_clock_past_renewal # rubocop:disable Metrics/AbcSize
    stripe.v1.test_helpers.test_clocks.advance(clock.id, { frozen_time: 32.days.from_now.to_i })
    60.times do
      break if stripe.v1.test_helpers.test_clocks.retrieve(clock.id).status == 'ready'

      sleep 2
    end
    expect(stripe.v1.test_helpers.test_clocks.retrieve(clock.id).status).to eq('ready')
  end

  it 'moves the subscription on to the next period when the renewal is paid' do
    subscription = subscribe_with(:ok)
    first_end = subscription.reload.current_period_end

    run_clock_past_renewal
    deliver_stripe_events(types: %w[invoice.])

    expect(subscription.reload.current_period_end).to be > first_end
    expect(subscription.status).to eq('active')
  end

  it 'marks the subscription past due when the renewal card is declined' do
    subscription = subscribe_with(:ok)
    break_the_card(subscription)

    run_clock_past_renewal
    deliver_stripe_events(types: %w[invoice.])

    expect(subscription.reload.status).to eq('past_due')
    expect(BetterTogether::Billing::Event.where(processor: 'stripe', event_type: 'stripe.invoice.payment_failed')).to exist
  end
end
