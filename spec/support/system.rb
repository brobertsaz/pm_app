# Capybara clears the browser for every site at once ("*"), which Chrome no longer accepts, so name the one it was on
# shortcut: patches Capybara 3.40, remove when a later version clears storage by itself
module ClearOwnSite
  # Chrome's answer when the page changes while it is being read, which is worth another look
  def invalid_element_errors = [*super, Selenium::WebDriver::Error::UnknownError]

  private

  def execute_cdp(command, params = {})
    return super unless command == 'Storage.clearDataForOrigin' && params[:origin] == '*'

    super('Network.clearBrowserCookies')
    super(command, params.merge(origin: session.server.base_url))
  end
end

# The browser tests run the built pages in a real Chrome, with live updates going through memory
Capybara.enable_aria_label = true

RSpec.configure do |config|
  config.before(type: :system) do |example|
    require 'capybara/selenium/driver'
    Capybara::Selenium::Driver::ChromeDriver.prepend(ClearOwnSite)
    skip 'Run npm run build && npm run build:css first' unless Rails.root.join('app/assets/builds/application.js').exist?
    driven_by :selenium, using: :headless_chrome, screen_size: [1300, 900], options: { name: example.metadata[:motion] ? :moving : :still } do |options|
      # Or every wobble would be waited out
      options.add_argument('--force-prefers-reduced-motion') unless example.metadata[:motion]
    end
  end

  config.after(type: :system) do
    expect(page.driver.browser.logs.get(:browser).select { |entry| entry.level == 'SEVERE' }.map(&:message)).to be_empty
  end

  config.around(type: :system) do |example|
    cable = ActionCable.server.config.cable
    ActionCable.server.config.cable = { 'adapter' => 'async' }
    ActionCable.server.restart
    example.run
  ensure
    ActionCable.server.config.cable = cable
    ActionCable.server.restart
  end
end
