-- The words on the title strips that the plugin hyprbars draws. The hypr.lua of a theme asks for them:
--   says(window)         the name of the app as the bar says it, and what its window shows without that name
--   words(name, title)   a function of the theme that makes the words of a strip of them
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

return {
  says = says,
  words = function(words)
    local bars = hl.plugin.hyprbars
    local function set(w) if w.mapped then pcall(bars.set_title, w, words(says(w))) end end
    for _, event in ipairs({ "window.open", "window.title", "window.class" }) do hl.on(event, set) end
    for _, w in ipairs(hl.get_windows()) do set(w) end
    -- The next theme may want the title as it is.
    hl.on("config.unload", function() for _, w in ipairs(hl.get_windows()) do pcall(bars.set_title, w) end end)
  end,
}
