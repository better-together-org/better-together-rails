# frozen_string_literal: true

require 'capybara/rspec'
require 'tmpdir'

Capybara.server = :puma, { Silent: true }
Capybara.server_host = '127.0.0.1'
Capybara.always_include_port = true

# Same headless driver as community-engine-rails. The browser is the Chrome that ships on GitHub's ubuntu-latest
# runners (not the chromium-browser apt package, which pulls a snap from the Snap Store and fails when it times out).
# Capybara 3.40.0 resets Chrome with Storage.clearDataForOrigin origin '*', which Chrome 158 rejects with
# "invalid argument: * is not a valid URL" (teamcapybara/capybara#2865). Until Capybara ships a fix, clear
# cookies for every origin and local storage for the origin the example last visited. Remove once fixed upstream.
require 'capybara/selenium/driver'
module ChromeResetWithoutWildcardOrigin
  def reset!
    @last_origin = begin
      uri = URI.parse(current_url)
      "#{uri.scheme}://#{uri.host}:#{uri.port}" if uri.scheme.to_s.start_with?('http')
    rescue StandardError
      nil
    end
    super
  end

  def execute_cdp(cmd, params = {})
    return super unless cmd == 'Storage.clearDataForOrigin' && params[:origin] == '*'

    super('Network.clearBrowserCookies', {})
    return unless @last_origin && params[:storageTypes].to_s.include?('local_storage')

    super(cmd, origin: @last_origin, storageTypes: 'local_storage')
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWithoutWildcardOrigin)

Capybara.register_driver :selenium_chrome_headless do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  %w[--headless --disable-gpu --no-sandbox --disable-dev-shm-usage --window-size=1400,1400].each do |arg|
    options.add_argument(arg)
  end
  options.add_argument("--user-data-dir=#{Dir.mktmpdir("chrome-#{Process.pid}-")}")

  Capybara::Selenium::Driver.new(
    app,
    browser: :chrome,
    options:,
    http_client: Selenium::WebDriver::Remote::Http::Default.new(
      read_timeout: Integer(ENV.fetch('SELENIUM_READ_TIMEOUT', 45))
    )
  )
end

Capybara.javascript_driver = :selenium_chrome_headless
Capybara.default_driver = :rack_test

# Quit every browser the run started, so none outlives the suite (a leaked Chrome per session once hung a host).
RSpec.configure do |config|
  config.after(:suite) do
    Capybara.send(:session_pool).each_value { |session| session.driver.quit if session.driver.respond_to?(:quit) }
    Capybara.reset_sessions!
  end
end
