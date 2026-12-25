-- Hyprland config of the test session that tools/nest.sh starts.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "1" })
hl.config({
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true, disable_watchdog_warning = true, background_color = "rgb(0e0e0e)" },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})
for i = 1, 3 do hl.workspace_rule({ workspace = tostring(i), persistent = true }) end
hl.window_rule({ match = { class = "^(mpv|notes|Bitwarden)$" }, workspace = "2 silent" })
require("aryshell.init")
