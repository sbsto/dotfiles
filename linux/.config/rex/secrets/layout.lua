-- rex do ~/.config/rex/secrets/layout.lua
-- Opens a dedicated standalone Secrets window on LAB (works on desktop and phone).
local win, err = rex.session.new_window{
  window_label = "Secrets",
  layout = rex.layout.block{ flavor = "dev.secrets.main", label = "Secrets" },
  focus = true,
}
if not win then error("secrets: cannot create window: " .. tostring(err), 0) end
local id = win.block_ids and win.block_ids[1]
if not win.window_id or not id then error("secrets: Rex returned an incomplete window", 0) end
local _, focus_err = rex.session.focus_block{ block_id = id }
if focus_err then error("secrets: created " .. win.window_id .. " but focus failed: " .. tostring(focus_err), 0) end
return win
