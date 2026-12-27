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
    // Which files of a theme's folder can hang on the desktop: not the parts of other screens, and of a picture that has one
    // for the day, the light look or an hour only the first.
    function walls(files) {
        return files.filter(file => {
            const name = file.replace(/\.\w+$/, ""), first = name.replace(/-(light|day|dusk|21)$/, "");
            return !/^(preview|lock|logo|panel|near)$/.test(name) && (first === name || !files.some(other => [first, first + "-dark"].includes(other.replace(/\.\w+$/, ""))));
        });
    }
    // The six of them around the one that hangs, for a list with six places: a click on the last goes further.
    function six(files, hung) {
        const first = Math.max(0, Math.min(files.indexOf(hung) - 2, files.length - 6));
        return files.slice(first, first + 6);
    }
}
