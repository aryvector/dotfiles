-- The words on the title strips that the plugin hyprbars draws. The hypr.lua of a theme asks for them:
--   says(window)         the name of the app as the bar says it, and what its window shows without that name
--   words(name, title)   a function of the theme that makes the words of a strip of them; the window itself is the third argument
--   dress(theme, how)    the whole strip of a floating window, from shell/themes/<theme>/strip: a picture before the title, the
--                        ornament and three buttons at the right end. how: { look, bar, ink, rest, off, font, weight, words }: which
--                        "looks" of strip.json or nil, the colours of the strip and its title in use, the same while it rests,
--                        their font, and the function for words()
local names = { dolphin = "files", texteditor = "notes", gedit = "notes", qbittorrent = "torrents", ["brave-browser"] = "brave", ["code-oss"] = "code", ["aryshell-code"] = "code" }

local function says(w)
  local class = w.class:lower():match("([^.]*)$")
  local name = names[class] or class:gsub("[-_]", " ")
  local title = w.title:gsub("%c", " ")
  -- "projects — Dolphin": the end only repeats the app.
  local rest, last = title:match("^(.*%S)%s+[-–—]+%s+(.-)%s*$")
  if last and (last:lower() == class or last:lower() == name) then title = rest end
  if title:lower() == class or title:lower() == name then title = "" end
  return name ~= "" and name or "window", title
end

local function words(words)
  local bars = hl.plugin.hyprbars
  local said = {}
  local function set(w, only)
    if not w.mapped then return end
    local name, title = says(w)
    local now = words(name, title, w)
    if only and said[w.address] == now then return end
    said[w.address] = now
    pcall(bars.set_title, w, now)
  end
  for _, event in ipairs({ "window.open", "window.title", "window.class" }) do hl.on(event, function(w) set(w) end) end
  -- floats.lua calls this when a floating window has another size, too: what has room depends on it.
  function aryshell_strips() for _, w in ipairs(hl.get_windows()) do set(w, true) end end
  aryshell_strips()
  -- The next theme may want the title as it is.
  hl.on("config.unload", function() for _, w in ipairs(hl.get_windows()) do pcall(bars.set_title, w) end end)
end

-- The pieces are characters in colour, see tools/strip.py. Hyprland reads the list of fonts once, when it starts: one that is newer
-- would show as empty boxes, so until the next login the strip has plain signs. The first time this runs in a session it writes down
-- which fonts there are, with their time.
local function fonts()
  local sign = os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or ""
  local path = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hypr/" .. sign .. "/aryshell-strips"
  local file, now = io.open(path), ""
  local first = file and file:read("a")
  if file then file:close() end
  local list = io.popen("cd '" .. ((os.getenv("XDG_DATA_HOME") or os.getenv("HOME") .. "/.local/share") .. "/fonts"):gsub("'", "'\\''") .. "' 2>/dev/null && stat -Lc '%n %Y' aryshell-*/AryshellStrip*.ttf 2>/dev/null")
  if list then now = list:read("a") list:close() end
  if not first then
    first = os.time() - (tonumber(sign:match("_(%d+)_")) or 0) < 60 and now or "none"
    file = io.open(path, "w")
    if file then file:write(first) file:close() end
  end
  return first, now
end
local function known(font)
  local first, now = fonts()
  local line = now:match("[^\n]*/" .. font .. "%.ttf %d+")
  return line ~= nil and first:find(line, 1, true) ~= nil
end
local function dress(theme, how)
  local bars = hl.plugin and hl.plugin.hyprbars
  if not bars then return end
  local file = io.open((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/aryshell/../shell/themes/" .. theme .. "/strip/strip.json")
  local say, row = file:read("a"), {}
  file:close()
  local function number(name) return tonumber(say:match('"' .. name .. '"%s*:%s*(%d+)')) end
  for wide in say:gmatch('%[%s*"[^"]*"%s*,%s*(%d+)%s*%]') do row[#row + 1] = tonumber(wide) end
  local look = how.look and " " .. how.look or ""
  local drawn = known("AryshellStrip" .. theme .. look:sub(2))
  hl.config({ plugin = { hyprbars = {
    bar_height = number("high"), bar_color = how.rest or how.bar, col = { text = how.off or how.ink }, inactive_button_color = 0,
    bar_text_font = drawn and how.font .. ", Aryshell Strip " .. theme .. look or "sans-serif", bar_text_size = drawn and number("size") or 18, bar_text_weight = how.weight,
    bar_text_align = "left", bar_padding = drawn and 0 or 14, bar_button_padding = drawn and 0 or 8, bar_part_of_window = true, bar_precedence_over_border = true, bar_blur = false,
  } } })
  hl.window_rule({ match = { float = false }, ["hyprbars:no_bar"] = true })
  hl.window_rule({ match = { content = "game" }, ["hyprbars:no_bar"] = true })
  hl.window_rule({ match = { title = "^(?i:picture[-\\s]?in[-\\s]?picture).*$" }, ["hyprbars:no_bar"] = true })
  hl.window_rule({ match = { float = true, focus = true }, ["hyprbars:bar_color"] = how.bar, ["hyprbars:title_color"] = how.ink })
  local does = { 'hl.dsp.window.float({ action = "disable" })', 'hl.dsp.window.fullscreen({ mode = "maximized" })', "hl.dsp.window.close()" }
  -- From right to left. The last three cells are the buttons, the others are ornament.
  for i = #row, drawn and 1 or #row - 2, -1 do
    local act = does[i - #row + 3]
    bars.add_button({ bg_color = "rgba(00000000)", fg_color = how.ink, size = drawn and row[i] or 30, icon = drawn and utf8.char(0x10E001 + i - 1) or ({ "◫", "□", "×" })[i - #row + 3], action = act and "hyprctl -q dispatch '" .. act .. "'" or "true" })
  end
  local cap, taken = drawn and number("cap") and utf8.char(0x10E000) .. " " or "", 0
  if drawn then for _, wide in ipairs(row) do taken = taken + wide end end
  words(function(name, title, w)
    -- A small window has no room for a title beside the ornament: three dots would be all there is of it.
    local room = w.size.x - taken - (cap ~= "" and number("cap") or 0)
    if drawn and room < 4 * number("size") then return room > number("size") and cap ~= "" and cap or " " end
    return cap .. how.words(name, title)
  end)
end

return { says = says, words = words, dress = dress }
