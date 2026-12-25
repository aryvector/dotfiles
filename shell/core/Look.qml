pragma Singleton
import Quickshell

// What the parts of a theme follow besides their own colours. `aryshell light`, `dark` and `wallpaper` change it.
Singleton {
    readonly property bool light: Themes.now.look === "light"
    // Less or no motion: a theme leaves out what only decorates.
    readonly property string motion: Themes.now.motion
    function shows(widget) { return !Themes.now.hidden.includes(widget) }
    // The picture of a theme's desktop as a file url, "" for none.
    function picture(id) {
        const name = Themes.now.wallpaper[id] ?? Themes.json(id).picture ?? "";
        return name && !/^\.|\//.test(name) ? Themes.pictures + id + "/" + encodeURIComponent(name) : "";
    }
}
