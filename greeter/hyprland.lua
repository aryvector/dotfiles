-- The Hyprland that shows the login screen, see greeter/start. No keys, no windows, no config of any user.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

-- The keyboard of the system: /etc/vconsole.conf, which localectl writes. Where it only names one for the text console,
-- systemd has a list of what that is here.
local function lines(path)
  local file = io.open(path)
  return file and file:lines() or function() end
end
local set = {}
for line in lines("/etc/vconsole.conf") do
  local key, value = line:match('^%s*([%u_]+)%s*=%s*["\']?([^"\']*)')
  if key then set[key] = value:match("^(.-)%s*$") end
end
if not set.XKBLAYOUT and set.KEYMAP then
  for line in lines("/usr/share/systemd/kbd-model-map") do
    local keymap, layout, model, variant, options = line:match("^([^#%s]%S*)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)")
    if keymap == set.KEYMAP then
      local function word(w) return w ~= "-" and w or nil end
      set.XKBLAYOUT, set.XKBMODEL, set.XKBVARIANT, set.XKBOPTIONS = layout, word(model), word(variant), word(options)
      break
    end
  end
end

hl.config({
  input = { kb_layout = set.XKBLAYOUT or "us", kb_model = set.XKBMODEL or "", kb_variant = set.XKBVARIANT or "", kb_options = set.XKBOPTIONS or "" },
  -- A login screen that crashed may come back and take the keys again, as in hypr/init.lua.
  misc = { allow_session_lock_restore = true, lockdead_screen_delay = 0, disable_hyprland_logo = true, disable_splash_rendering = true,
    disable_watchdog_warning = true, background_color = "rgb(0e0e0e)" },
  ecosystem = { no_update_news = true, no_donation_nag = true },
  animations = { enabled = false },
  xwayland = { enabled = false },
  cursor = { inactive_timeout = 5 },
})
hl.on("hyprland.start", function() hl.exec_cmd("/usr/share/aryshell-login/screen") end)
