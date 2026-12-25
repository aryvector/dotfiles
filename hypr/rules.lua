-- Small apps float in the middle, in three sizes; everything else tiles. Loaded after the owner's own rules, so where
-- both name a size or a place, this one counts.
local sizes = {
  { 0.30, 0.45, { "org.gnome.Calculator", "Bitwarden", "Mullvad VPN", "org.pulseaudio.pavucontrol", "blueman-manager", "nm-connection-editor" } },
  { 0.50, 0.60, { "org.kde.dolphin", "org.gnome.TextEditor", "nwg-look", "qt6ct", "vesktop", "discord", "org.qbittorrent.qBittorrent" } },
  { 0.70, 0.75, { "mpv", "heroic", "net.lutris.Lutris", "io.github.Faugus.faugus-launcher" } },
}
-- Dolphin's progress and settings windows have its class and are not modal. The titles are those of the CachyOS rule.
local titles = {
  ["org.kde.dolphin"] = "negative:^(Moving.*|Create New.*|Extract.*|Compress.*|Copying.*|Progress.*|Configure.*|Properties.*|Choose\\sApplication.*)$",
}

-- Where a window was when it was last closed: class or "pip" -> { x, y, w, h }, x and y counted from the corner of its monitor.
local file = (os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/aryshell/places"
local places = {}
for line in (io.open(file) and io.lines(file) or function() end) do
  local key, x, y, w, h = line:match("^(.-)\t(-?%d+)\t(-?%d+)\t(%d+)\t(%d+)$")
  if key then places[key] = { x, y, w, h } end
end

local place = {} -- class or "pip" -> sets the rule for its next window
local function rule(key, match, size)
  local last
  place[key] = function()
    local at = places[key]
    -- Hyprland takes a new size into a rule that exists, but no new position. So: the old one off, a new one on.
    if last then last:set_enabled(false) end
    last = hl.window_rule({
      match = match,
      float = true,
      center = not at and key ~= "pip" or nil, -- Hyprland centres on false too
      -- The monitor may have become smaller since.
      move = at and { "max(0, min(" .. at[1] .. ", monitor_w - " .. at[3] .. "))", "max(0, min(" .. at[2] .. ", monitor_h - " .. at[4] .. "))" } or nil,
      size = at and { at[3], at[4] } or size,
      tag = "+aryshell-at-" .. key,
    })
  end
  place[key]()
end
for _, s in ipairs(sizes) do
  for _, class in ipairs(s[3]) do
    rule(class:lower(), { class = "^(?i:" .. class:gsub("%.", "\\.") .. ")$", title = titles[class], modal = false }, { "monitor_w*" .. s[1], "monitor_h*" .. s[2] })
  end
end
rule("pip", { title = "^(?i:picture[-\\s]?in[-\\s]?picture)" })
hl.window_rule({ match = { class = "^mpv$" }, keep_aspect_ratio = true })
hl.window_rule({ match = { modal = true }, float = true, center = true })

-- Hyprland's own memory (persistent_size) knows no positions, and a size rule switches it off.
hl.on("window.close", function(w)
  local key
  for _, tag in ipairs(w.tags) do key = key or tag:match("^aryshell%-at%-(.*)%*$") end
  if not key or not w.floating or not w.monitor or w.fullscreen ~= 0 then return end
  local at = { w.at.x - w.monitor.x, w.at.y - w.monitor.y, w.size.x, w.size.y }
  for i, n in ipairs(at) do at[i] = math.floor(n + 0.5) end
  if places[key] and table.concat(places[key], " ") == table.concat(at, " ") then return end
  places[key] = at
  place[key]()
  local out = io.open(file, "w")
  if not out then return end
  for name, spot in pairs(places) do out:write(name, "\t", table.concat(spot, "\t"), "\n") end
  out:close()
end)
