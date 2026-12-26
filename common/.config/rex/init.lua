rex.bind("alt+h", "pane.focus", { direction = "left" })
rex.bind("alt+j", "pane.focus", { direction = "down" })
rex.bind("alt+k", "pane.focus", { direction = "up" })
rex.bind("alt+l", "pane.focus", { direction = "right" })

require("mgr.init")

local secrets = io.open((os.getenv("HOME") or "") .. "/.config/rex/secrets/init.lua", "r")
if secrets then
  secrets:close()
  require("secrets.init")
end
