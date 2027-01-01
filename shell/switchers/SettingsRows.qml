import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services

// What stands in the settings window, without a face: SettingsWindow.qml draws it. A row is
//   { id, name, note, kind, ... }   kind: head, line { value }, switch { on, set(on) }, choice { value, all: [[value, text]], set(value) },
//                                   step { value, by(±1) }, pick { value, all: [{ id, name }], now, set(id) }, town, button { value, run() }
// Notifications, the timer and the shortcuts have a file of their own, because their services do.
QtObject {
    id: root
    readonly property var words: ({ notifications: "notifications, sound" })
    function title(section) { return words[section] ?? section }
    readonly property var rows: Settings.open ? ({ general, weather, programs, notifications: notices.rows, timer: timer.rows, theme, shortcuts: keys.rows, about })[Settings.section] : []

    property var notices: SettingsNotices {}
    property var timer: SettingsTimer {}
    property var keys: SettingsKeys {}
    property var clock: SystemClock { precision: SystemClock.Minutes }

    // Never, or after so many minutes. A time that was written into the file by hand is shown too.
    function minutes(seconds) { return [...new Set([0, 300, 600, 900, 1800, 3600, seconds])].sort((a, b) => a - b).map(s => [s, s ? String(Math.round(s / 60 * 10) / 10) : "never"]) }
    readonly property var general: [
        { id: "hours", name: "clock", note: "now it is " + Settings.time(clock.date), kind: "choice", value: Choice.data.hours, all: [["24", "24 hours"], ["12", "12 hours"]], set: v => Choice.set({ hours: v }) },
        { id: "dates", name: "date", note: Settings.date(clock.date, "dddd d MMMM yyyy").toLowerCase(), kind: "choice", value: Choice.data.dates, all: [["day", "25 dec"], ["month", "dec 25"]], set: v => Choice.set({ dates: v }) },
        { id: "week", name: "first day of the week", note: "in every calendar", kind: "choice", value: Choice.data.week, all: [["monday", "monday"], ["sunday", "sunday"]], set: v => Choice.set({ week: v }) },
        { id: "lock", name: "lock the screen", note: "after so many minutes without a key or the mouse", kind: "choice", value: Idle.times[0] || 0, all: minutes(Idle.times[0] || 0), set: v => Idle.setTimes(v, Idle.times[1] || 0) },
        { id: "dark", name: "turn the screen off", note: "after so many minutes without a key or the mouse", kind: "choice", value: Idle.times[1] || 0, all: minutes(Idle.times[1] || 0), set: v => Idle.setTimes(Idle.times[0] || 0, v) },
        { id: "awake", name: "stay awake", note: "no lock, no dark screen and no sleep until it is off again", kind: "switch", on: Idle.awake, set: v => Idle.setAwake(v) },
        { id: "lyrics", name: "words of the song", note: "lrclib.net is asked with the title and the artist", kind: "switch", on: Lyrics.allowed, set: v => Settings.tell(["lyrics", v ? "on" : "off"]) }
    ]

    // ---- weather
    readonly property var weather: [
        { id: "town", name: "town", note: !Weather.place ? "without one there is no weather and nobody is asked" : Weather.text || "asking for the weather", kind: "town" },
        ...(Weather.place ? [{ id: "off", name: "turn the weather off", note: `now open-meteo.com is asked for ${Weather.place[1]}, ${Weather.place[2]}, your town to about 11 km`, kind: "button", value: "off", run: () => Weather.off() }] : [])
    ]

    // ---- programs
    readonly property var programs: [["browser", "browser", "links and web pages"], ["terminal", "terminal", "for programs without a window, and updates"], ["files", "files", "folders"],
        ["editor", "text editor", "notes and text files"], ["pictures", "pictures", "photos and drawings"], ["video", "video", "films and clips"]].map(([kind, name, note]) => {
            const found = Settings.programs[kind], all = found?.all ?? [];
            const now = kind === "terminal" ? all.find(p => p.run === Settings.terminal || p.run.endsWith("/" + Settings.terminal))?.id ?? "" : found?.now ?? "";
            return { id: kind, name, note, kind: "pick", now, all, value: all.find(p => p.id === now)?.name ?? (kind === "terminal" ? Settings.terminal : found ? "none yet" : "…"), set: id => Settings.setProgram(kind, id) };
        })

    // ---- theme
    property var follow: FileView { path: Mode.dir + "/apps.json"; blockLoading: true; printErrors: false; watchChanges: true; onFileChanged: reload(); onLoadFailed: text }
    readonly property bool following: { try { return !!JSON.parse(follow.text()).on } catch (e) { return false } }
    // The cursor that is on: a theme, or theme:kind. Each keeps a size of its own.
    readonly property string pointer: Themes.now.mix[Themes.now.theme]?.cursor ?? Themes.now.theme
    readonly property string pointerName: { const [id, kind] = pointer.split(":"), t = Themes.json(id); return `${t.name}, ${(t.cursors?.[kind] ?? t.parts.cursor)[0]}` }
    readonly property int pointerSize: Choice.data.pointers[pointer.replace(":", "-")] ?? 28
    readonly property var theme: [
        { id: "theme", name: "theme", note: `${Themes.json(Themes.now.theme).name}: ${Themes.json(Themes.now.theme).line}`, kind: "button", value: "choose", run: () => Switch.start("themes") },
        { id: "wallpaper", name: "wallpaper", note: "the pictures of this theme", kind: "button", value: "choose", run: () => Switch.start("pictures") },
        { id: "mix", name: "mix", note: "the clock, icons or cursor of another theme", kind: "button", value: "choose", run: () => Switch.start("mix") },
        { id: "look", name: "light or dark", note: Choice.data.sun ? Sun.text : "by the sun: light in the day, dark at night", kind: "choice", value: Choice.data.sun ? "sun" : Choice.data.look, all: [["dark", "dark"], ["light", "light"], ["sun", "by the sun"]],
            set: v => Choice.set(v === "sun" ? { sun: true, look: Sun.up ? "light" : "dark" } : { sun: false, look: v }) },
        ...(following ? [{ id: "pointer", name: "size of the cursor", note: `for ${pointerName}; every cursor keeps its own`, kind: "step", value: pointerSize + " px",
            by: n => Choice.set({ pointers: Object.assign({}, Choice.data.pointers, { [pointer.replace(":", "-")]: Math.max(16, Math.min(64, pointerSize + 4 * n)) }) }) }] : []),
        { id: "rotate", name: "a new wallpaper by itself", note: "every half hour, while the desktop is empty", kind: "switch", on: Choice.data.rotate, set: v => Choice.set({ rotate: v }) },
        { id: "motion", name: "motion", note: "less leaves out what only decorates", kind: "choice", value: Choice.data.motion, all: [["full", "full"], ["less", "less"], ["none", "none"]], set: v => Choice.set({ motion: v }) },
        { id: "apps", name: "programs follow the theme", note: "terminal, editor, files and the cursor; off puts back what they had", kind: "switch", on: following, set: v => Settings.tell(["apps", v ? "on" : "off"]) }
    ]

    // ---- about
    property var facts: []
    property var asking: Process {
        // The last commit is the version: this is installed by a link to its folder.
        command: ["sh", "-c", `cd -P "$1" || exit; echo "aryshell	$(git log -1 --format='%cs · %h' 2>/dev/null || echo 'a copy without its history')"
            echo "hyprland	$(hyprctl version -j | jq -r .version)"; echo "quickshell	$(qs --version 2>/dev/null | grep -oE '[0-9]+[.][0-9.]+' | head -1)"; bin/aryshell doctor 2>/dev/null | sed -nE 's/^(ok|missing) +/\\1\\t/p'`, "sh", Quickshell.shellPath("..")]
        stdout: StdioCollector { onStreamFinished: root.facts = text.trim().split("\n").map(line => line.split("\t")) }
    }
    readonly property bool wanted: Settings.open && Settings.section === "about"
    onWantedChanged: if (wanted) asking.running = true
    readonly property var parts: facts.filter(f => f[0] === "ok" || f[0] === "missing")
    readonly property var gaps: parts.filter(f => f[0] === "missing")
    readonly property var about: [
        ...["aryshell", "hyprland", "quickshell"].map(name => ({ id: name, name, note: "", kind: "line", value: facts.find(f => f[0] === name)?.[1] ?? "…" })),
        { id: "doctor", name: "check", note: "what aryshell needs from this computer", kind: "button", value: asking.running ? "looking…" : "look again", run: () => asking.running = true },
        { id: "result", name: !parts.length ? "looking…" : gaps.length ? `${gaps.length} of ${parts.length} missing` : `all ${parts.length} are there`, kind: "head" },
        ...gaps.map(f => ({ id: "gap " + f[1], name: f[1], note: "", kind: "line", value: "missing", alarm: true }))
    ]
}
