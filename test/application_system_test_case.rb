require "test_helper"

# Capybara 3.40 resets Chrome by sending Storage.clearDataForOrigin with origin "*",
# which Chrome 158 rejects ("* is not a valid URL"). Clear cookies the supported way
# instead. Remove once Capybara ships a fix.
module ChromeResetWorkaround
  def execute_cdp(cmd, **args)
    if cmd == "Storage.clearDataForOrigin" && args[:origin] == "*"
      browser.manage.delete_all_cookies
    else
      super
    end
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWorkaround)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]
end
