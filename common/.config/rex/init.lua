rex.bind("alt+h", "pane.focus", { direction = "left" })
rex.bind("alt+j", "pane.focus", { direction = "down" })
rex.bind("alt+k", "pane.focus", { direction = "up" })
rex.bind("alt+l", "pane.focus", { direction = "right" })

-- The first setup validates Rex before installing its module link.
local config = (os.getenv("HOME") or "") .. "/.config/rex/"
local function installed(name)
  local file = io.open(config .. name .. "/init.lua", "r")
  if not file then return false end
  file:close()
  return true
end
if installed("inko") then
  require("inko.init")
elseif installed("mgr") then
  require("mgr.init")
end

if installed("secrets") then
  require("secrets.init")
end
