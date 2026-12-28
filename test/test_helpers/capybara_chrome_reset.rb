require "capybara/selenium/driver"

# O Chrome 158+ recusa a origem "*" que o Capybara 3.40 usa para limpar o navegador entre os
# testes. Já corrigido no Capybara (teamcapybara/capybara#2868), ainda sem versão lançada:
# apague este arquivo quando atualizar a gem.
module CapybaraChromeReset
  private
    def execute_cdp(command, params = {})
      if command == "Storage.clearDataForOrigin" && params[:origin] == "*"
        super("Network.clearBrowserCookies")
        super(command, origin: session.server.base_url, storageTypes: "local_storage")
      else
        super
      end
    end
end

Capybara::Selenium::Driver::ChromeDriver.prepend CapybaraChromeReset
