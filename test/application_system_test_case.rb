require "test_helper"

# Capybara 3.40 resets Chrome by sending Storage.clearDataForOrigin with origin "*",
# which Chrome 158 rejects ("* is not a valid URL"). Clear all of the browser's
# cookies instead (the page is already about:blank here). Remove once Capybara ships a fix.
module ChromeResetWorkaround
  def execute_cdp(cmd, **args)
    if cmd == "Storage.clearDataForOrigin" && args[:origin] == "*"
      super("Network.clearBrowserCookies")
    else
      super
    end
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWorkaround)

# Sheets slide up and toasts fade; a click mid-animation can miss its target.
Capybara.disable_animation = true

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]
end
