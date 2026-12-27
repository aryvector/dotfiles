pragma Singleton
import QtQuick
import Quickshell

// What to call an application, and which of the theme's emblems it has. Everything else gets its own icon and name.
Singleton {
    readonly property var known: [
        [/^brave/i, "brave", "brave"], [/^kitty$/, "kitty", "kitty"], [/^code|^vscod|^aryshell-code$/i, "code", "code"],
        [/dolphin$/i, "dolphin", "files"], [/TextEditor$|^gnome-text-editor$|gedit|^notes$/i, "editor", "notes"], [/^steam$/i, "steam", "steam"],
        [/heroic/i, "heroic", "heroic"], [/lutris/i, "lutris", "lutris"], [/blender/i, "blender", "blender"],
        [/^obs$|obsproject/i, "obs", "obs"], [/^mpv$/, "mpv", "mpv"], [/bitwarden/i, "bitwarden", "bitwarden"],
        [/mullvad/i, "mullvad", "mullvad"], [/qbittorrent/i, "qbittorrent", "torrents"], [/claude/i, "claude", "claude"]
    ]

    // A tray icon: its id is often made up, but the title or the tooltip names the app.
    function ofTray(item) {
        const app = known.find(k => [item.id, item.title, item.tooltipTitle].some(text => k[0].test(text)));
        const named = item.icon.match(/^image:\/\/icon\/([^?]+)$/);   // an icon of the theme, which may lack it
        return { emblem: app?.[1] ?? "", name: item.tooltipTitle || item.title || item.id || "?", source: named ? Quickshell.iconPath(named[1], true) : item.icon };
    }

    // A program that only gives a name, as with a notification. `id` is that of its .desktop file, if it says one.
    function named(name, id, icon) {
        const entry = id && DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id || name), app = known.find(k => k[0].test(id) || k[0].test(name));
        return app ? { emblem: app[1], name: app[2] } : { emblem: "", name, icon: entry?.icon || icon };
    }

    // An installed app, from its .desktop file.
    function ofEntry(entry) {
        const app = known.find(k => k[0].test(entry.id) || k[0].test(entry.startupClass));
        return app ? { emblem: app[1], name: app[2] } : { emblem: "", name: entry.name, icon: entry.icon };
    }

    function of(w) {
        const id = w?.wayland?.appId || w?.lastIpcObject?.class || "";
        const app = known.find(k => k[0].test(id));
        if (app) return { emblem: app[1], name: app[2] };
        const entry = DesktopEntries.heuristicLookup(id);
        return { emblem: "", name: entry?.name ?? (id.split(".").pop() || "window"), icon: entry?.icon ?? id };
    }

    // The title of a window, or "" when it only repeats what the app is called.
    function title(w) {
        const title = w?.title ?? "", same = title.toLowerCase();
        return [of(w).name, w?.wayland?.appId, w?.lastIpcObject?.class].some(name => name?.toLowerCase() === same) ? "" : title;
    }
}
