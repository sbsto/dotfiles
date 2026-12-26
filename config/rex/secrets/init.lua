-- Standalone Secrets plugin for Rex (independent of mgr).
if rex.plugin then
  rex.plugin{ name = "dev.secrets", module = "secrets.app" }
end
