-- Standalone Rex Secrets panel for LAB.
-- Monochrome, zero left accent bars, desktop + phone (390px) ready.
-- Security: never decrypts on render; never uses self:input{}; secret values
-- are buffered in masked Lua state only, piped strictly via stdin, and cleared
-- immediately after submission or cancellation.

local unpack = table.unpack or unpack
local HOME = os.getenv("HOME") or ""
local CLI = os.getenv("LAB_SECRETS_BIN") or (HOME .. "/.local/bin/lab-secrets")
local MAX_COL = 92
local NARROW_W = 68

-- Adaptive monochrome 256-colour ramp (works on both light and dark themes).
local style = rex.tui.style
local C = {
  ink = 255, text = 253, muted = 249, dim = 246, faint = 243, rule = 239,
  surface = 234, select = 234, cursor_bg = 255, cursor_fg = 232,
}
if not pcall(style, { fg = C.faint, bg = C.select }) then
  C = {
    ink = "#eceae4", text = "#d6d2ca", muted = "#a8a39a", dim = "#827d75",
    faint = "#5e5a54", rule = "#3a3733",
    surface = "#242220", select = "#2a2825", cursor_bg = "#eceae4", cursor_fg = "#1b1a17",
  }
end

local S = {
  ink = style{ fg = C.ink },
  ink_b = style{ fg = C.ink, bold = true },
  text = style{ fg = C.text },
  muted = style{ fg = C.muted },
  dim = style{ fg = C.dim },
  faint = style{ fg = C.faint },
  rule = style{ fg = C.rule },
  tab = style{ fg = C.dim },
  tab_on = style{ fg = C.ink, bold = true, underline = true },
  sel = style{ bg = C.select },
  sel_b = style{ fg = C.ink, bg = C.select, bold = true },
  sel_text = style{ fg = C.text, bg = C.select },
  sel_muted = style{ fg = C.muted, bg = C.select },
  sel_dim = style{ fg = C.dim, bg = C.select },
  sel_faint = style{ fg = C.faint, bg = C.select },
  surf = style{ bg = C.surface },
  surf_b = style{ fg = C.ink, bg = C.surface, bold = true },
  surf_text = style{ fg = C.ink, bg = C.surface },
  surf_dim = style{ fg = C.dim, bg = C.surface },
  cursor = style{ fg = C.cursor_fg, bg = C.cursor_bg },
}

-- Normalize shifted keys across Rex preview versions.
local SHIFTED = {
  ["/"] = "?", ["1"] = "!", ["2"] = "@", ["3"] = "#", ["4"] = "$", ["5"] = "%",
  ["6"] = "^", ["7"] = "&", ["8"] = "*", ["9"] = "(", ["0"] = ")", ["-"] = "_",
  ["="] = "+", ["["] = "{", ["]"] = "}", ["\\"] = "|", [";"] = ":", ["'"] = "\"",
  [","] = "<", ["."] = ">", ["`"] = "~",
}
local function norm_key(ev)
  local k = ev.key or ""
  local base = k:match("^shift%+(.)$")
  if not base then return k end
  local t = ev.text
  if type(t) == "string" and #t == 1 and t:match("%g") then return t end
  return base:match("%a") and base:upper() or SHIFTED[base] or k
end

-- UTF-8 helpers for accurate bullet counts and clean backspace.
local function is_cont(b) return b ~= nil and b >= 0x80 and b < 0xC0 end
local function utf8_len(str)
  local n = 0
  for i = 1, #str do
    if not is_cont(str:byte(i)) then n = n + 1 end
  end
  return n
end
local function utf8_pop(str)
  if #str == 0 then return "" end
  local i = #str
  while i > 1 and is_cont(str:byte(i)) do i = i - 1 end
  return str:sub(1, i - 1)
end

local function trim(s) return ((s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function one_line(s) return trim((tostring(s or "")):gsub("[%c]+", " "):gsub("%s+", " ")) end
local function width(s) return rex.text.width(s or "") end
local function trunc(s, w)
  if w <= 0 then return "" end
  return rex.text.truncate(s or "", w)
end
local function plural(n, one, many) return tostring(n) .. " " .. (n == 1 and one or many) end

-- Strip any accidental occurrence of a submitted value before showing errors.
local function safe_err(raw, secret_val)
  local msg = one_line(raw or "")
  if secret_val and #secret_val > 0 then
    local escaped = secret_val:gsub("([^%w])", "%%%1")
    msg = msg:gsub(escaped, "••••••••")
  end
  if #msg > 140 then msg = msg:sub(1, 137) .. "..." end
  return msg
end

-- ============================================================================
-- Backend CLI calls (read-only metadata + stdin-only secret writes)
-- ============================================================================

local function run_cli(args, opts)
  local cmd = { CLI }
  for _, a in ipairs(args) do cmd[#cmd + 1] = a end
  local o = { timeout = (opts and opts.timeout) or 8 }
  if opts and opts.stdin ~= nil then o.stdin = opts.stdin end
  local res, err = rex.exec(cmd, o)
  if opts and opts.stdin ~= nil then o.stdin = nil end
  if not res then
    return nil, tostring(err or "failed to run lab-secrets")
  end
  return res, nil
end

local function parse_json(text)
  if type(text) ~= "string" or trim(text) == "" then return nil, "empty response" end
  local ok, data = pcall(rex.json.decode, text)
  if not ok then return nil, "invalid JSON response" end
  return data, nil
end

local function normalize_scopes(data)
  local list = type(data) == "table" and (data.scopes or (data[1] ~= nil and data or {})) or {}
  local out = {}
  for _, item in ipairs(list) do
    if type(item) == "string" then
      out[#out + 1] = { id = item, label = item:sub(1, 1):upper() .. item:sub(2) }
    elseif type(item) == "table" then
      local id = item.id or item.name or item.scope
      if type(id) == "string" and id ~= "" then
        local label = item.label or item.title or item.name or id
        if label == id then label = id:sub(1, 1):upper() .. id:sub(2) end
        out[#out + 1] = {
          id = id,
          label = label,
          count = tonumber(item.count or item.key_count or item.keys_count),
          backend = item.backend or item.provider,
        }
      end
    end
  end
  local meta = {}
  if type(data) == "table" then
    meta.tpm = data.tpm
    meta.hardware = data.hardware or data.backend or data.key_type
    meta.total = tonumber(data.total or data.total_keys or data.count)
    meta.recipient = data.recipient or data.status
  end
  return out, meta
end

local function normalize_keys(data)
  local list = type(data) == "table" and (data.keys or data.secrets or data.entries or data.items or (data[1] ~= nil and data or {})) or {}
  local out = {}
  for _, item in ipairs(list) do
    if type(item) == "string" then
      out[#out + 1] = { key = item, desc = "", as_file = false, updated = "" }
    elseif type(item) == "table" then
      local key = item.key or item.name or item.id
      if type(key) == "string" and key ~= "" then
        local as_file = item.as_file == true or item.file == true or item.kind == "file" or item.type == "file"
        out[#out + 1] = {
          key = key,
          desc = one_line(item.desc or item.description or item.note or ""),
          as_file = as_file,
          updated = one_line(item.updated or item.updated_at or item.modified or ""),
          tags = type(item.tags) == "table" and item.tags or {},
        }
      end
    end
  end
  local meta = {}
  if type(data) == "table" then
    meta.tpm = data.tpm
    meta.hardware = data.hardware or data.backend or data.key_type
    meta.count = tonumber(data.count or data.total)
  end
  return out, meta
end

-- ============================================================================
-- State management
-- ============================================================================

local function ensure(s)
  local c = s.cache
  if not c.init then
    c.init = true
    c.scopes = {}
    c.keys = {}
    c.meta = {}
    c.scope_idx = 1
    c.sel = 1
    c.scroll = 0
    c.mode = "list" -- list | add | update | delete | reveal | help
    c.flash = nil
    c.backend_ok = true
    c.loading = false
    c.form = nil
    c.revealed = nil
  end
  return c
end

local function current_scope(c)
  return c.scopes[c.scope_idx]
end

local function current_key(c)
  return c.keys[c.sel]
end

local function clear_revealed(c)
  if c.revealed then
    c.revealed.value = ""
    c.revealed.value = nil
    c.revealed.wrapped = nil
    c.revealed.wrap_w = nil
    c.revealed.key = ""
    c.revealed.expires = 0
    c.revealed = nil
  end
end

local function clear_form(c)
  if c.form then
    c.form.value = ""
    c.form.value = nil
    c.form.key = ""
    c.form.desc = ""
    c.form = nil
  end
end

local function set_flash(c, msg)
  c.flash = msg
end

local function refresh_keys(s)
  local c = ensure(s)
  local sc = current_scope(c)
  if not sc then
    c.keys = {}
    c.sel = 1
    c.scroll = 0
    return
  end
  local res, err = run_cli({ "list", "--scope", sc.id, "--json" }, { timeout = 8 })
  if not res then
    c.backend_ok = false
    set_flash(c, "Could not reach lab-secrets: " .. safe_err(err))
    return
  end
  if not res.ok then
    local em = safe_err(res.stderr ~= "" and res.stderr or res.stdout)
    set_flash(c, em ~= "" and em or "Could not list secrets")
    return
  end
  local data, jerr = parse_json(res.stdout)
  if not data then
    set_flash(c, "Could not read list output: " .. jerr)
    return
  end
  local keys, kmeta = normalize_keys(data)
  c.keys = keys
  if kmeta.hardware then c.meta.hardware = kmeta.hardware end
  if kmeta.tpm ~= nil then c.meta.tpm = kmeta.tpm end
  sc.count = #keys
  if c.sel > #keys then c.sel = math.max(1, #keys) end
  if c.sel < 1 then c.sel = 1 end
  if c.scroll >= c.sel then c.scroll = math.max(0, c.sel - 1) end
  c.backend_ok = true
end

local function refresh_all(s, keep_flash)
  local c = ensure(s)
  if c.loading then return end
  c.loading = true
  local prev_id = current_scope(c) and current_scope(c).id or s.state.scope
  clear_revealed(c)
  local res, err = run_cli({ "scopes", "--json" }, { timeout = 8 })
  if not res then
    c.backend_ok = false
    c.scopes = {}
    c.keys = {}
    c.loading = false
    local em = tostring(err or "")
    if em:find("no such file") or em:find("not found") then
      set_flash(c, "lab-secrets isn't installed yet.")
    else
      set_flash(c, "Could not reach lab-secrets: " .. safe_err(em))
    end
    s:redraw()
    return
  end
  if not res.ok then
    local em = safe_err(res.stderr ~= "" and res.stderr or res.stdout)
    c.backend_ok = false
    c.loading = false
    set_flash(c, em ~= "" and em or "lab-secrets is not ready yet")
    s:redraw()
    return
  end
  local data, jerr = parse_json(res.stdout)
  if not data then
    c.backend_ok = false
    c.loading = false
    set_flash(c, "Could not read scopes output: " .. jerr)
    s:redraw()
    return
  end
  local scopes, meta = normalize_scopes(data)
  c.scopes = scopes
  c.meta = meta
  c.backend_ok = true
  local found = 1
  if prev_id then
    for i, sc in ipairs(scopes) do
      if sc.id == prev_id then found = i break end
    end
  end
  c.scope_idx = found
  if current_scope(c) then s.state.scope = current_scope(c).id end
  if not keep_flash then c.flash = nil end
  refresh_keys(s)
  c.loading = false
  s:redraw()
end

local function switch_scope(s, delta)
  local c = ensure(s)
  if #c.scopes <= 1 then return end
  c.scope_idx = ((c.scope_idx - 1 + delta) % #c.scopes) + 1
  c.sel = 1
  c.scroll = 0
  s.state.scope = c.scopes[c.scope_idx].id
  clear_revealed(c)
  c.flash = nil
  refresh_keys(s)
  s:redraw()
end

local function toggle_reveal(s)
  local c = ensure(s)
  if c.mode == "reveal" then
    clear_revealed(c)
    c.mode = "list"
    c.flash = "Hidden"
    s:redraw()
    return
  end
  local sc = current_scope(c)
  local item = current_key(c)
  if not sc or not item then return end
  local res, err = run_cli({ "get", "--scope", sc.id, "--key", item.key }, { timeout = 10 })
  if not res then
    set_flash(c, "Could not reveal " .. item.key .. ": " .. safe_err(err))
    s:redraw()
    return
  end
  if not res.ok then
    local em = safe_err(res.stderr ~= "" and res.stderr or res.stdout)
    set_flash(c, em ~= "" and em or ("Could not reveal " .. item.key))
    s:redraw()
    return
  end
  c.revealed = {
    key = item.key,
    scope = sc.label,
    as_file = item.as_file == true,
    value = res.stdout or "",
    expires = os.time() + 30,
  }
  c.mode = "reveal"
  c.flash = nil
  s:redraw()
end

local function open_add(s)
  local c = ensure(s)
  clear_revealed(c)
  if not current_scope(c) then
    set_flash(c, "No scope selected. Press r to refresh.")
    s:redraw()
    return
  end
  c.mode = "add"
  c.flash = nil
  c.form = { step = 1, key = "", desc = "", as_file = false, value = "" }
  s:redraw()
end

local function open_update(s)
  local c = ensure(s)
  local item = current_key(c)
  if not item then
    open_add(s)
    return
  end
  c.mode = "update"
  c.flash = nil
  c.form = {
    step = 4, -- straight to blind masked value entry
    key = item.key,
    desc = item.desc or "",
    as_file = item.as_file == true,
    value = "",
  }
  s:redraw()
end

local function open_delete(s)
  local c = ensure(s)
  if not current_key(c) then return end
  c.mode = "delete"
  c.flash = nil
  s:redraw()
end

local function submit_form(s)
  local c = ensure(s)
  local sc = current_scope(c)
  local f = c.form
  if not sc or not f then return end

  local key = trim(f.key)
  local desc = trim(f.desc)
  local as_file = f.as_file == true
  local val = f.value or ""

  if key == "" then
    f.step = 1
    set_flash(c, "Enter a secret name first.")
    s:redraw()
    return
  end
  if val == "" then
    f.step = 4
    set_flash(c, "Paste or type a value first.")
    s:redraw()
    return
  end

  -- Clear Lua form buffer immediately before spawning process.
  f.value = ""
  f.value = nil
  local args = { "set", "--scope", sc.id, "--key", key }
  if as_file then args[#args + 1] = "--as-file" end
  if desc ~= "" then
    args[#args + 1] = "--desc"
    args[#args + 1] = desc
  end

  local res, err = run_cli(args, { stdin = val, timeout = 10 })
  local check_val = val
  val = nil

  if not res then
    set_flash(c, "Could not save " .. key .. ": " .. safe_err(err, check_val))
    check_val = nil
    clear_form(c)
    c.mode = "list"
    s:redraw()
    return
  end
  if not res.ok then
    local raw = res.stderr ~= "" and res.stderr or res.stdout
    local em = safe_err(raw, check_val)
    check_val = nil
    set_flash(c, em ~= "" and ("Save failed: " .. em) or ("Could not save " .. key))
    clear_form(c)
    c.mode = "list"
    s:redraw()
    return
  end
  check_val = nil

  local action = (c.mode == "update") and "Updated " or "Saved "
  clear_form(c)
  c.mode = "list"
  refresh_keys(s)
  -- Focus the saved key cleanly.
  for i, item in ipairs(c.keys) do
    if item.key == key then c.sel = i break end
  end
  set_flash(c, action .. key .. " in " .. sc.label)
  s:redraw()
end

local function confirm_delete(s)
  local c = ensure(s)
  local sc = current_scope(c)
  local item = current_key(c)
  c.mode = "list"
  if not sc or not item then s:redraw() return end
  local key = item.key
  local res, err = run_cli({ "delete", "--scope", sc.id, "--key", key }, { timeout = 8 })
  if not res then
    set_flash(c, "Could not delete " .. key .. ": " .. safe_err(err))
    s:redraw()
    return
  end
  if not res.ok then
    local em = safe_err(res.stderr ~= "" and res.stderr or res.stdout)
    set_flash(c, em ~= "" and ("Delete failed: " .. em) or ("Could not delete " .. key))
    s:redraw()
    return
  end
  refresh_keys(s)
  set_flash(c, "Deleted " .. key .. " from " .. sc.label)
  s:redraw()
end

local function run_reencrypt(s)
  local c = ensure(s)
  c.mode = "list"
  set_flash(c, "Re-encrypting vault...")
  s:redraw()
  local res, err = run_cli({ "reencrypt" }, { timeout = 20 })
  if not res then
    set_flash(c, "Re-encrypt failed: " .. safe_err(err))
    s:redraw()
    return
  end
  if not res.ok then
    local em = safe_err(res.stderr ~= "" and res.stderr or res.stdout)
    set_flash(c, em ~= "" and ("Re-encrypt failed: " .. em) or "Re-encrypt failed")
    s:redraw()
    return
  end
  refresh_all(s, true)
  set_flash(c, "Vault re-encrypted with current hardware key")
  s:redraw()
end

-- ============================================================================
-- Input handling (plain + masked in-pane editor; never uses self:input{})
-- ============================================================================

local function sanitize_value_input(raw, as_file)
  local t = (raw or ""):gsub("\r\n", "\n"):gsub("\r", "\n")
  if as_file then
    return t
  end
  return (t:gsub("\n", ""))
end

local function append_to_form(c, text)
  local f = c.form
  if not f or type(text) ~= "string" or text == "" then return end
  if f.step == 1 then
    local clean = text:gsub("[%c%s]+", "")
    f.key = f.key .. clean
  elseif f.step == 2 then
    local clean = text:gsub("[%c]+", " ")
    f.desc = f.desc .. clean
  elseif f.step == 4 then
    f.value = (f.value or "") .. sanitize_value_input(text, f.as_file)
  end
end

local function handle_paste(s, ev)
  local c = ensure(s)
  if not ev or type(ev.text) ~= "string" or ev.text == "" then return end
  if c.mode == "add" or c.mode == "update" then
    append_to_form(c, ev.text)
    c.flash = nil
    s:redraw()
  end
end

local function handle_form_key(s, ev)
  local c = ensure(s)
  local f = c.form
  local k = ev.key or ""
  if k == "escape" or k == "esc" or k == "ctrl+c" then
    clear_form(c)
    c.mode = "list"
    c.flash = nil
    s:redraw()
    return
  end
  if k == "tab" or k == "down" then
    if c.mode == "update" then
      local order = { [4] = 2, [2] = 3, [3] = 4 }
      f.step = order[f.step] or 4
    else
      f.step = (f.step % 4) + 1
    end
    c.flash = nil
    s:redraw()
    return
  end
  if k == "shift+tab" or k == "up" then
    if c.mode == "update" then
      local order = { [4] = 3, [3] = 2, [2] = 4 }
      f.step = order[f.step] or 4
    else
      f.step = ((f.step - 2) % 4) + 1
    end
    c.flash = nil
    s:redraw()
    return
  end
  if k == "ctrl+u" then
    if f.step == 1 then f.key = ""
    elseif f.step == 2 then f.desc = ""
    elseif f.step == 4 then f.value = ""
    end
    s:redraw()
    return
  end
  if k == "enter" or k == "return" then
    if c.mode == "add" and f.step < 4 then
      f.step = f.step + 1
      s:redraw()
      return
    end
    submit_form(s)
    return
  end
  if f.step == 3 then
    if k == " " or k == "space" or k == "left" or k == "right" or k == "h" or k == "l" then
      f.as_file = not f.as_file
      s:redraw()
    end
    return
  end
  if k == "backspace" then
    if f.step == 1 then f.key = utf8_pop(f.key)
    elseif f.step == 2 then f.desc = utf8_pop(f.desc)
    elseif f.step == 4 then f.value = utf8_pop(f.value or "")
    end
    s:redraw()
    return
  end
  if ev.text and ev.text ~= "" and not k:find("^ctrl%+") and not k:find("^alt%+") then
    append_to_form(c, ev.text)
    c.flash = nil
    s:redraw()
  end
end

local function handle_key(s, ev)
  local nk = norm_key(ev)
  if nk ~= ev.key then
    local copy = {}
    for k, v in pairs(ev) do copy[k] = v end
    copy.key, ev = nk, copy
  end
  local c = ensure(s)
  local k = ev.key or ""

  if c.mode == "add" or c.mode == "update" then
    handle_form_key(s, ev)
    return
  end
  if c.mode == "delete" then
    if k == "y" or k == "Y" then
      confirm_delete(s)
    else
      c.mode = "list"
      c.flash = "Canceled"
      s:redraw()
    end
    return
  end
  if c.mode == "reveal" then
    clear_revealed(c)
    c.mode = "list"
    if k == "v" or k == "escape" or k == "esc" or k == "ctrl+c" or k == " " then
      c.flash = "Hidden"
      s:redraw()
      return
    end
  end
  if c.mode == "help" then
    if k == "R" then
      run_reencrypt(s)
    else
      c.mode = "list"
      s:redraw()
    end
    return
  end

  if k == "j" or k == "down" then
    if #c.keys > 0 and c.sel < #c.keys then
      c.sel = c.sel + 1
      s:redraw()
    end
  elseif k == "k" or k == "up" then
    if c.sel > 1 then
      c.sel = c.sel - 1
      s:redraw()
    end
  elseif k == "g" or k == "home" then
    c.sel = 1
    s:redraw()
  elseif k == "G" or k == "end" then
    if #c.keys > 0 then c.sel = #c.keys end
    s:redraw()
  elseif k == "tab" or k == "]" or k == "l" or k == "right" then
    switch_scope(s, 1)
  elseif k == "shift+tab" or k == "[" or k == "h" or k == "left" then
    switch_scope(s, -1)
  elseif k == "a" or k == "n" then
    open_add(s)
  elseif k == "e" or k == "enter" or k == "return" then
    open_update(s)
  elseif k == "d" or k == "backspace" then
    open_delete(s)
  elseif k == "v" then
    toggle_reveal(s)
  elseif k == "r" or k == "ctrl+r" then
    refresh_all(s, false)
  elseif k == "R" then
    run_reencrypt(s)
  elseif k == "?" then
    c.mode = "help"
    s:redraw()
  end
end

-- ============================================================================
-- Rendering (monochrome, ZERO left accent bars, desktop + 390px phone ready)
-- ============================================================================

local function status_badge(c)
  if not c.backend_ok then return "Not ready" end
  local total = c.meta and c.meta.total
  if not total then
    local sum, known = 0, false
    for _, sc in ipairs(c.scopes) do
      if sc.count then
        sum = sum + sc.count
        known = true
      end
    end
    total = known and sum or #c.keys
  end
  local hw = (c.meta and c.meta.tpm == false) and "Software key" or "TPM 2.0"
  return hw .. " · " .. plural(total, "key", "keys")
end

local function draw_header(f, c, narrow)
  local row1 = f:row(1)
  row1:print(1, 1, S.ink_b("Secrets"))
  local badge = status_badge(c)
  local avail = f.width - width("Secrets") - 2
  if avail > 8 then
    f:print_right(1, S.muted(trunc(badge, avail)))
  end

  local row2 = f:row(2)
  local x = 1
  for i, sc in ipairs(c.scopes) do
    local label = sc.label
    if not narrow and sc.count then label = label .. " " .. tostring(sc.count) end
    local on = i == c.scope_idx
    local w = width(label)
    if x + w > f.width + 1 then
      if x < f.width then row2:print(x, 1, S.faint("…")) end
      break
    end
    row2:print(x, 1, (on and S.tab_on or S.tab)(label))
    x = x + w + (narrow and 2 or 3)
  end
  if #c.scopes == 0 then
    row2:print(1, 1, S.faint(c.backend_ok and "No scopes found" or "Waiting for lab-secrets"))
  end

  f:row(3):print(1, 1, S.rule(string.rep("─", math.max(1, f.width))))
end

local function draw_footer(f, c, narrow)
  local h = f.height
  if c.flash and c.flash ~= "" then
    f:row(h - 1):print(1, 1, S.muted(trunc(c.flash, f.width)))
  end
  local hint
  if c.mode == "add" or c.mode == "update" then
    hint = narrow and "Tab next  Enter save  Ctrl+U clear  Esc cancel"
      or "Tab move field   Enter save   Space toggle storage   Ctrl+U clear   Esc cancel"
  elseif c.mode == "delete" then
    hint = "y delete   any other key cancel"
  elseif c.mode == "reveal" then
    hint = narrow and "v / Esc hide  (auto-hides)" or "v / Esc hide   auto-hides in 30s"
  elseif c.mode == "help" then
    hint = "R re-encrypt vault   any other key close"
  else
    hint = narrow and "a add  e edit  v view  d del  r sync  Tab"
      or "a add   e update   v reveal   d delete   r refresh   Tab scope   ? help"
  end
  f:row(h):print(1, 1, S.faint(trunc(hint, f.width)))
end

local function draw_list(body, c, narrow)
  if #c.keys == 0 then
    local sc = current_scope(c)
    local msg = not c.backend_ok and "Waiting for lab-secrets to be installed."
      or (sc and ("No secrets in " .. sc.label .. " yet.") or "No scopes available.")
    body:print(1, 2, S.muted(trunc(msg, body.width)))
    local sub = not c.backend_ok and "Press r to check again."
      or (sc and "Press a to add your first secret." or "Press r to refresh.")
    body:print(1, 3, S.faint(trunc(sub, body.width)))
    return
  end

  local row_h = narrow and 2 or 1
  local cap = math.max(1, math.floor(body.height / row_h))
  if c.sel <= c.scroll then c.scroll = c.sel - 1 end
  if c.sel > c.scroll + cap then c.scroll = c.sel - cap end
  c.scroll = math.max(0, math.min(c.scroll, math.max(0, #c.keys - cap)))

  local max_key = 18
  for _, item in ipairs(c.keys) do
    local kw = width(item.key)
    if kw > max_key then max_key = kw end
  end
  max_key = math.min(max_key, math.max(16, math.floor(body.width * 0.36)))

  local y = 1
  for idx = c.scroll + 1, math.min(#c.keys, c.scroll + cap) do
    local item = c.keys[idx]
    local on = idx == c.sel
    local k_st = on and S.sel_b or S.ink
    local m_st = on and S.sel_muted or S.muted
    local d_st = on and S.sel_dim or S.dim
    local f_st = on and S.sel_faint or S.faint

    if narrow then
      local r1 = body:row(y)
      if on then r1:fill(S.sel) end
      local right_txt = item.as_file and "file  ••••••••" or "••••••••"
      local rw = width(right_txt)
      local kw = math.max(4, body.width - rw - 2)
      r1:print(1, 1, k_st(trunc(item.key, kw)))
      body:print_right(y, m_st(right_txt))
      local r2 = body:row(y + 1)
      if on then r2:fill(S.sel) end
      local sub = item.desc ~= "" and item.desc or (item.as_file and "Stored as file" or "Environment value")
      r2:print(1, 1, f_st(trunc(sub, body.width - 1)))
      y = y + 2
    else
      local r = body:row(y)
      if on then r:fill(S.sel) end
      local col_x = 2
      r:print(col_x, 1, k_st(trunc(item.key, max_key)))
      local mask_x = col_x + max_key + 3
      r:print(mask_x, 1, m_st("••••••••"))
      local meta_x = mask_x + 11
      local parts = {}
      if item.as_file then parts[#parts + 1] = "file" end
      if item.desc ~= "" then parts[#parts + 1] = item.desc end
      local meta = table.concat(parts, "  ·  ")
      if meta ~= "" and meta_x < body.width then
        r:print(meta_x, 1, d_st(trunc(meta, body.width - meta_x)))
      end
      y = y + 1
    end
  end

  if #c.keys > cap then
    local info = (c.scroll + 1) .. "–" .. math.min(#c.keys, c.scroll + cap) .. " of " .. #c.keys
    body:print_right(body.height, S.faint(info))
  end
end

local function draw_field(body, y, label, display, active, placeholder, right_note)
  local w = body.width
  body:print(1, y, (active and S.ink_b or S.dim)(label))
  local box = body:row(y + 1)
  if active then
    box:fill(S.surf)
    if display == "" then
      box:print(2, 1, S.cursor(" "), S.surf_dim(trunc(placeholder or "", math.max(1, w - 4))))
    else
      local max_v = math.max(4, w - 4)
      local shown = display
      if width(shown) > max_v then
        local target = math.max(1, max_v - 1)
        local cut = #shown
        local cols = 0
        while cut > 0 and cols < target do
          cut = cut - 1
          if not is_cont(shown:byte(cut + 1)) then cols = cols + 1 end
        end
        shown = "…" .. shown:sub(cut + 1)
      end
      box:print(2, 1, S.surf_text(shown), S.cursor(" "))
    end
  else
    local text = display ~= "" and display or (placeholder or "")
    box:print(2, 1, (display ~= "" and S.text or S.faint)(trunc(text, math.max(1, w - 3))))
  end
  if right_note and right_note ~= "" then
    body:print_right(y, S.faint(right_note))
  end
end

local function draw_form(body, c)
  local f = c.form
  local sc = current_scope(c)
  local title = c.mode == "update"
    and ("Update " .. f.key)
    or ("Add secret to " .. (sc and sc.label or ""))
  body:print(1, 1, S.ink_b(trunc(title, body.width)))
  if c.mode == "update" then
    body:print(1, 2, S.faint(trunc("Blind overwrite — the current value is never shown.", body.width)))
  else
    body:print(1, 2, S.faint(trunc("Encrypted at rest. Input is hidden while typing or pasting.", body.width)))
  end

  local y = 4
  if c.mode == "add" then
    draw_field(body, y, "Name", f.key, f.step == 1, "e.g. OPENAI_API_KEY")
    y = y + 3
  end

  draw_field(body, y, "Note (optional)", f.desc, f.step == 2, "What this secret is for")
  y = y + 3

  local storage_label = f.as_file and "File (preserves newlines)" or "Environment value"
  body:print(1, y, (f.step == 3 and S.ink_b or S.dim)("Storage"))
  local srow = body:row(y + 1)
  if f.step == 3 then srow:fill(S.surf) end
  local st = f.step == 3 and S.surf_text or S.text
  srow:print(2, 1, st(trunc(storage_label .. (f.step == 3 and "  (Space to switch)" or ""), math.max(1, body.width - 2))))
  y = y + 3

  -- Masked value rendering: strictly bullets, never plaintext.
  local val = f.value or ""
  local chars = utf8_len(val)
  local bullets = string.rep("•", math.min(chars, math.max(8, body.width - 6)))
  local note = chars == 0 and "" or plural(chars, "char", "chars")
  if f.as_file and chars > 0 then
    local _, nl = val:gsub("\n", "\n")
    note = plural(nl + 1, "line", "lines") .. " · " .. note
  end
  draw_field(body, y, "Value (hidden)", bullets, f.step == 4, "Paste or type secret value", note)
end

local function draw_delete(body, c)
  local sc = current_scope(c)
  local item = current_key(c)
  if not item or not sc then return end
  body:print(1, 2, S.ink_b(trunc("Delete " .. item.key .. "?", body.width)))
  body:print(1, 4, S.muted(trunc("Scope: " .. sc.label, body.width)))
  body:print(1, 5, S.dim(trunc("This removes the stored entry from the vault.", body.width)))
  body:print(1, 7, S.ink("y"), S.dim(" to delete   "), S.ink("any other key"), S.dim(" to cancel"))
end

local function wrap_plain(text, w)
  w = math.max(8, w)
  local out = {}
  local raw = (text or ""):gsub("\r\n", "\n"):gsub("\r", "\n")
  if raw == "" then return { "" } end
  for part in (raw .. "\n"):gmatch("(.-)\n") do
    if part == "" then
      out[#out + 1] = ""
    else
      local rest = part
      while #rest > 0 do
        if width(rest) <= w then
          out[#out + 1] = rest
          break
        end
        local cut, cols = 0, 0
        while cut < #rest do
          local nxt = cut + 1
          while nxt < #rest and is_cont(rest:byte(nxt + 1)) do nxt = nxt + 1 end
          if cols + 1 > w and cut > 0 then break end
          cut, cols = nxt, cols + 1
        end
        out[#out + 1] = rest:sub(1, cut)
        rest = rest:sub(cut + 1)
      end
    end
  end
  return out
end

local function draw_reveal(body, c)
  local rv = c.revealed
  if not rv then return end
  local rem = math.max(0, (rv.expires or 0) - os.time())
  body:print(1, 1, S.ink_b(trunc(rv.key, math.max(8, body.width - 14))))
  body:print_right(1, S.faint("hides in " .. tostring(rem) .. "s"))
  local sub = rv.scope .. (rv.as_file and " · file secret" or " · env value")
  body:print(1, 2, S.faint(trunc(sub, body.width)))
  local wrap_w = math.max(8, body.width - 2)
  if not rv.wrapped or rv.wrap_w ~= wrap_w then
    rv.wrapped = wrap_plain(rv.value or "", wrap_w)
    rv.wrap_w = wrap_w
  end
  local lines = rv.wrapped
  local max_lines = math.max(1, body.height - 4)
  for i = 1, math.min(#lines, max_lines) do
    local row = body:row(i + 3)
    row:fill(S.surf)
    row:print(2, 1, S.surf_text(lines[i]))
  end
  if #lines > max_lines then
    body:print(1, body.height, S.faint(trunc("… " .. plural(#lines - max_lines, "more line", "more lines"), body.width)))
  end
end

local function draw_help(body, c)
  body:print(1, 1, S.ink_b("Secrets shortcuts"))
  local rows = {
    { "j / k  ↑ / ↓", "Move selection" },
    { "Tab  [ / ]  ← / →", "Switch scope" },
    { "v", "Reveal / hide value (auto-hides in 30s)" },
    { "a", "Add a new secret (masked input)" },
    { "e / Enter", "Update selected value blindly" },
    { "d", "Delete selected secret (asks y/N)" },
    { "r", "Refresh scopes and key list" },
    { "R", "Re-encrypt vault with hardware key" },
    { "Esc", "Cancel form, hide value, or close" },
  }
  local y = 3
  local kw = math.min(20, math.floor(body.width * 0.42))
  for _, pair in ipairs(rows) do
    if y > body.height - 2 then break end
    body:print(1, y, S.ink(trunc(pair[1], kw)))
    body:print(kw + 2, y, S.muted(trunc(pair[2], math.max(1, body.width - kw - 2))))
    y = y + 1
  end
  if y + 1 <= body.height then
    body:print(1, y + 1, S.faint(trunc("Stored values are never decrypted or shown in this view.", body.width)))
  end
end

local function draw(s, frame)
  local c = ensure(s)
  local inner = frame
  if frame.width >= 16 then
    local col_w = math.min(MAX_COL, frame.width - 2)
    local pad = math.max(1, math.floor((frame.width - col_w) / 2))
    local _, rest = frame:cut_left(pad)
    inner = rest:cut_left(math.min(col_w, rest.width))
  end
  if inner.width < 12 or inner.height < 6 then
    inner:print(1, 1, S.muted("Secrets"))
    return
  end
  local narrow = inner.width < NARROW_W
  draw_header(inner, c, narrow)
  local _, rest = inner:cut_top(3)
  local body = rest:cut_bottom(2)
  if c.mode == "add" or c.mode == "update" then
    draw_form(body, c)
  elseif c.mode == "delete" then
    draw_delete(body, c)
  elseif c.mode == "reveal" then
    draw_reveal(body, c)
  elseif c.mode == "help" then
    draw_help(body, c)
  else
    draw_list(body, c, narrow)
  end
  draw_footer(inner, c, narrow)
end

local function state_method(s)
  local c = ensure(s)
  local ids = {}
  for _, sc in ipairs(c.scopes) do ids[#ids + 1] = sc.id end
  local sc = current_scope(c)
  -- Never expose secret values or masked input buffer lengths here.
  return {
    scope = sc and sc.id or nil,
    scopes = ids,
    count = #c.keys,
    mode = c.mode,
    backend_ready = c.backend_ok,
    status = status_badge(c),
  }
end

rex.block_type{
  name = "dev.secrets.main",
  title = "Secrets",
  create = function(s)
    ensure(s)
    refresh_all(s, false)
    s:every(30, function(b)
      local c = ensure(b)
      if c.mode == "list" then refresh_all(b, true) end
    end)
    s:every(1, function(b)
      local c = ensure(b)
      if c.mode == "reveal" and c.revealed then
        if os.time() >= (c.revealed.expires or 0) then
          clear_revealed(c)
          c.mode = "list"
          c.flash = "Hidden"
        end
        b:redraw()
      end
    end)
  end,
  draw = draw,
  key = handle_key,
  on = {
    paste = handle_paste,
  },
  methods = {
    refresh = function(s) refresh_all(s, false) end,
    state = state_method,
  },
}
