pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.core
import qs.services

// The theme switcher without a face: what can be chosen, what is chosen, and what each key does. A face draws it.
// Nothing changes on the desktop until Enter: the choice is made in `draft`, a copy of Choice.data.
Singleton {
    id: root
    property bool open: false
    property string level: "themes"      // or "pictures", "mix"
    property var draft: Choice.data
    property int sel: 0                  // in entries
    property int pick: 0                 // in pictures
    property int row: 0                  // in rows
    property int chip: 0                 // in the widgets
    property bool naming: false          // the keys write the name of a mix
    property string name
    property bool whole: false           // Space is held: the whole desktop
    property bool before: false          // o is held: the picture as it was
    property bool cut: false             // the next change is one without the lids
    property bool leaving: false         // a choice was made: the face makes way for it
    property string note                 // what a key just did, or why it did nothing
    onNoteChanged: if (note) forget.restart()
    Timer { id: forget; interval: 4000; onTriggered: root.note = "" }

    // ---- the faces: the one the owner has pinned, else the one the theme that is on asks for. Tab shows another for one visit.
    readonly property var faces: ({ gaze: "gaze", loop: "loop line", onair: "on air" })
    property string visit
    readonly property string face: [visit, Choice.data.face, Themes.json(Themes.now.theme)?.face].find(id => faces[id]) ?? "gaze"
    readonly property var words: ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]

    // ---- themes, then the mixes that were kept
    // A folder that is not there makes this list the folder the shell was started in.
    component Files: FolderListModel {
        property string wanted
        folder: wanted
        showDirs: false
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"]
        readonly property var names: status === FolderListModel.Ready && String(folder).replace(/\/$/, "") === wanted.replace(/\/$/, "") ? Array.from({ length: count }, (_, i) => get(i, "fileName")) : []
        function again() { folder = ""; folder = Qt.binding(() => wanted) }
    }
    Files { id: folders; wanted: Themes.folder; showDirs: true; showFiles: false; nameFilters: [] }
    readonly property var themes: folders.names.map(id => Themes.json(id)).filter(t => t).sort((a, b) => a.order - b.order)
    readonly property var entries: [...themes.map(t => ({ t })), ...draft.saved.filter(m => Themes.built(m.of)).map(m => ({ t: Themes.json(m.of), saved: m }))]
    readonly property var entry: entries[sel] ?? { t: Themes.json("menu") }
    readonly property var t: entry.t
    readonly property bool built: t.status !== "coming"
    function number(t) { return String(themes.findIndex(other => other.id === t.id) + 1).padStart(2, "0") }

    // A picture of each desktop, taken when it was last seen. One that was never on may bring its own.
    Files { id: stills; wanted: "file://" + root.stillFolder }
    readonly property string stillFolder: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/aryshell/stills"
    function still(id) {
        const i = stills.names.indexOf(id + ".jpg");
        return i < 0 ? { url: Themes.pictures + id + "/preview.jpg", when: "" }
            : { url: stills.wanted + "/" + id + ".jpg", when: Qt.locale("en_US").toString(stills.get(i, "fileModified"), "ddd d MMM").toLowerCase() };
    }

    // How long the theme has been on, as far as this shell knows.
    property date since: new Date()
    readonly property string running: Themes.now.theme
    onRunningChanged: since = new Date()

    // ---- wallpapers
    Files { id: files; wanted: Themes.pictures + (root.open ? root.t.id : Themes.now.theme) }
    Files { id: originals; wanted: files.wanted + "/originals" }
    readonly property var pictures: [...files.names.filter(file => !file.startsWith("preview.")).map(file => {
        const name = file.replace(/\.[^.]+$/, ""), own = originals.names.find(o => o.replace(/\.[^.]+$/, "") === name);
        return { file, name: name.replace(/[-_]+/g, " "), url: files.wanted + "/" + encodeURIComponent(file), eye: root.t.pictures?.[file]?.eye ?? 0.38, before: own ? originals.wanted + "/" + encodeURIComponent(own) : "" };
    }), { file: "", name: "no picture", url: "", eye: 0.38, before: "" }]
    function pictureOf(theme) { return draft.wallpaper[theme] ?? Themes.json(theme).picture ?? "" }
    readonly property int hanging: { const i = pictures.findIndex(p => p.file === pictureOf(t.id)); return i < 0 ? pictures.length - 1 : i }

    // ---- the mix
    readonly property var rows: [
        { key: "window", name: "window switching", say: "How you move between windows." },
        { key: "icons", name: "icons", say: "The apps in the bar, the switcher and the launcher." },
        { key: "clock", name: "clock", say: "The time on the empty desktop." },
        { key: "sounds", name: "sounds", say: "For the volume and a notification." },
        { key: "cursor", name: "cursor", say: "The arrow and its shapes." },
        { key: "fetch", name: "terminal", say: "What a new terminal greets you with." },
        { key: "light", name: "light" }, { key: "widgets", name: "widgets" }, { key: "motion", name: "motion" }
    ]
    readonly property string part: rows[row].key
    readonly property var givers: themes.filter(t => gives(t, part))
    function gives(t, part) { return t.status !== "coming" && !!t.parts?.[part] }
    // The theme a part would come from: the owner's pick, else the theme itself, else the main menu.
    function giver(part) {
        const id = draft.mix[t.id]?.[part];
        return themes.find(t => t.id === id && gives(t, part)) ?? [t, Themes.json("menu")].find(t => gives(t, part)) ?? null;
    }
    readonly property int foreign: rows.slice(0, 6).filter(row => (giver(row.key) ?? t).id !== t.id).length
    readonly property string borrowed: !foreign ? `all ${rows.length} are its own` : `${foreign} of ${rows.length} ${foreign === 1 ? "is" : "are"} borrowed`
    // The colours a part of a theme is drawn with now.
    function colours(t) { return Object.assign({}, t?.dark, Look.light ? t?.light : {}) }
    // What a theme brings, in words.
    function brings(t) {
        return t.status === "coming" ? "nothing yet, it is still being built"
            : t.changes ?? ["desktop, bar, notifications", ...rows.filter(row => t.parts?.[row.key]).map(row => row.name)].join(", ");
    }
    // Where the parts of a mix come from: "wired + obi".
    function made(mix) { return [mix.of, ...new Set(Object.values(mix.mix))].map(id => Themes.json(id)?.name ?? id).join(" + ") }
    function ownAgain() { change({ mix: Object.assign({}, draft.mix, { [t.id]: {} }) }) }
    function nameIt() { name = ""; naming = true }
    readonly property int light: draft.sun ? 2 : draft.look === "light" ? 1 : 0
    readonly property var motions: ["none", "less", "full"]

    function change(what) { draft = Object.assign({}, draft, what) }
    function take(part, id) {
        const own = Object.assign({}, draft.mix[t.id]);
        if (!id || id === t.id) delete own[part]; else own[part] = id;
        change({ mix: Object.assign({}, draft.mix, { [t.id]: own }) });
    }
    function setLight(i) { change([{ look: "dark", sun: false }, { look: "light", sun: false }, { look: Sun.up ? "light" : "dark", sun: true }][i]) }
    function toggle(widget) { change({ hidden: draft.hidden.includes(widget) ? draft.hidden.filter(w => w !== widget) : [...draft.hidden, widget] }) }
    // Left and right in a row of the mix.
    function turn(by) {
        const within = (i, n) => Math.max(0, Math.min(n - 1, i));
        if (part === "light") setLight(within(light + by, 3));
        else if (part === "motion") change({ motion: motions[within(motions.indexOf(draft.motion) + by, 3)] });
        else if (part === "widgets") chip = within(chip + by, t.widgets?.length ?? 0);
        else if (givers.length) take(part, givers[within(givers.findIndex(t => t.id === giver(part)?.id) + by, givers.length)].id);
        else note = "no theme has this part yet";
    }

    function keep() {
        const called = name.trim();
        naming = false;
        if (!called) return;
        const mix = { name: called, of: t.id, wallpaper: pictureOf(t.id), mix: draft.mix[t.id] ?? {}, look: draft.look, sun: draft.sun, hidden: draft.hidden, motion: draft.motion };
        const at = draft.saved.findIndex(m => m.name === called);     // in its old place, or `sel` would mean another one
        const saved = at < 0 ? [...draft.saved, mix] : draft.saved.map((m, i) => i === at ? mix : m);
        change({ saved });
        Choice.set({ saved });     // kept at once, whether the mix is put on or not
        note = called + " is kept";
    }
    // The draft from before the first mix was tried on: what a mix brings goes with it.
    property var plain: null
    function undress() {
        if (plain) draft = Object.assign({}, plain, { saved: draft.saved, face: draft.face, rotate: draft.rotate });
        plain = null;
    }
    function recall(mix) {
        undress();
        plain = draft;
        change({ theme: mix.of, look: mix.look, sun: mix.sun, hidden: mix.hidden, motion: mix.motion,
            wallpaper: Object.assign({}, draft.wallpaper, { [mix.of]: mix.wallpaper }), mix: Object.assign({}, draft.mix, { [mix.of]: mix.mix }) });
    }
    function wear(mix) {
        const i = entries.findIndex(e => e.saved?.name === mix.name);
        if (i >= 0) choose(i);
    }

    // ---- moving about
    function choose(i) {
        sel = Math.max(0, Math.min(entries.length - 1, i));
        if (entry.saved) return recall(entry.saved);
        undress();
        if (built) change({ theme: t.id });
    }
    function enter(where) {
        if (!built) return note = t.name + " is not built yet";
        level = where;
        if (where === "pictures") { files.again(); originals.again(); pick = Qt.binding(() => root.hanging) }
        row = chip = 0;
    }
    function step(by) {
        // The ring of loop line has no end.
        if (level === "themes") choose(face === "loop" ? (sel + by + entries.length) % entries.length : sel + by);
        else if (level === "pictures") pick = Math.max(0, Math.min(pictures.length - 1, pick + by));
        else row = Math.max(0, Math.min(rows.length - 1, row + by));
    }
    // The arrows. Gaze stands upright, loop line and on air lie down; the wallpapers of loop line stand two in a row.
    function go(dx, dy) {
        const lies = face !== "gaze";
        if (level === "mix") return (face === "onair") === !!dx ? step(dx || dy) : turn(dx || (part === "light" || part === "widgets" ? dy : -dy));
        if (level === "pictures" && face === "loop") return step(dx + 2 * dy);
        if (lies ? dx : dy) return step(dx || dy);
        if (level === "themes") return (lies ? dy : dx) > 0 ? enter("pictures") : undefined;
        if ((lies ? dy : dx) < 0) back();
    }
    function wheel(by) { if (level === "mix" && face === "onair") go(0, by); else step(by) }
    function back() { if (level === "themes") close(); else level = "themes" }
    function close() { open = leaving = whole = before = naming = false }
    function apply(asCut) {
        if (!built) return note = t.name + " is not built yet";
        if (level === "pictures") change({ wallpaper: Object.assign({}, draft.wallpaper, { [t.id]: pictures[pick].file }) });
        if (JSON.stringify(draft) === JSON.stringify(Choice.data)) return close();
        cut = !!asCut;
        Choice.set(draft);      // Change.qml closes the switcher when the new theme is there
        if (Themes.now === Choice.data) close();     // nothing on the screen is another
    }
    function start(where) {
        if (open && level === where) return close();
        draft = Choice.data;
        plain = null;
        sel = Math.max(0, themes.findIndex(t => t.id === Themes.now.theme));
        note = "";
        level = "themes";
        stills.again();
        if (where !== "themes") enter(where);
        open = true;
    }
    function other(which) {
        const all = themes.filter(t => t.status !== "coming" && !Themes.bad.includes(t.id)), i = all.findIndex(t => t.id === Choice.data.theme);
        if (all.length < 2) return open ? note = "there is no other theme yet" : Themes.say(`${all[0].name} is the only theme so far`, 1);
        const theme = all[(i + (which === "next" ? 1 : 1 + Math.floor(Math.random() * (all.length - 1)))) % all.length].id;
        if (open) change({ theme });
        Choice.set({ theme });
    }

    // ---- the keys, the same in every face
    function key(event) {
        if (leaving) return;
        const k = event.key, shift = event.modifiers & Qt.ShiftModifier;
        if (naming) {
            if (k === Qt.Key_Escape) naming = false;
            else if (k === Qt.Key_Return || k === Qt.Key_Enter) keep();
            else if (k === Qt.Key_Backspace) name = name.slice(0, -1);
            else if (/^[^\x00-\x1f\x7f]+$/.test(event.text) && name.length < 24) name += event.text;
            return;
        }
        if (k === Qt.Key_Space && !(level === "mix")) { if (!event.isAutoRepeat) whole = true; return }
        if (k === Qt.Key_O && level === "pictures") { if (!event.isAutoRepeat) before = true; return }
        // The top row by its place, as Hyprland's own keys: on AZERTY it types other signs.
        const code = event.nativeScanCode, digit = code >= 10 && code <= 20 ? code - 10 : "1234567890".indexOf(event.text || " ");
        switch (k) {
        case Qt.Key_Up: return go(0, -1);
        case Qt.Key_Down: return go(0, 1);
        case Qt.Key_Right: return go(1, 0);
        case Qt.Key_Left: return go(-1, 0);
        case Qt.Key_Return: case Qt.Key_Enter: return apply(shift);
        case Qt.Key_Escape: return level === "mix" ? back() : close();
        case Qt.Key_W: return level === "pictures" ? back() : enter("pictures");
        case Qt.Key_M: return level === "mix" ? back() : enter("mix");
        case Qt.Key_Backspace:
            if (level !== "mix") return back();
            if (shift) return ownAgain();
            return part === "light" ? setLight(0) : part === "motion" ? change({ motion: "full" }) : part === "widgets" ? change({ hidden: [] }) : take(part, "");
        case Qt.Key_Space: return part === "widgets" ? toggle(t.widgets[chip]) : turn(1);
        case Qt.Key_R: return other("random");
        case Qt.Key_S:
            if (level === "mix") nameIt();
            else if (level === "pictures") { change({ rotate: !draft.rotate }); Choice.set({ rotate: draft.rotate }) }
            return;
        case Qt.Key_Plus: case Qt.Key_Equal: if (level === "pictures") add(); return;
        case Qt.Key_Delete:
            if (entry.saved) { const saved = draft.saved.filter(m => m.name !== entry.saved.name); note = entry.saved.name + " is gone"; change({ saved }); Choice.set({ saved }); choose(sel) }
            return;
        case Qt.Key_Tab: case Qt.Key_Backtab: {
            const all = Object.keys(faces), by = k === Qt.Key_Backtab || shift ? -1 : 1;
            visit = all[(all.indexOf(face) + by + all.length) % all.length];
            return note = faces[visit] + (Choice.data.face === visit ? "" : ": p keeps it");
        }
        case Qt.Key_P: {
            const pinned = Choice.data.face === face ? "follow" : face;
            change({ face: pinned });
            Choice.set({ face: pinned });
            return note = pinned === "follow" ? "the switcher takes the face each theme asks for" : faces[pinned] + " stays, whatever the theme";
        }
        }
        if (k >= Qt.Key_F1 && k <= Qt.Key_F4) {
            const mix = draft.saved[k - Qt.Key_F1];
            if (!mix) return note = "no mix is kept there yet";
            wear(mix);
        } else if (digit < 0) return;
        else if (level === "themes") { if (digit < entries.length) choose(digit) }
        else if (level === "pictures") { if (digit < pictures.length) pick = digit }
        else if (row < 6 && themes[digit]) { if (gives(themes[digit], part)) take(part, themes[digit].id); else note = themes[digit].name + " has none of its own" }
    }
    function released(event) {
        if (event.isAutoRepeat) return;
        if (event.key === Qt.Key_Space) whole = false;
        else if (event.key === Qt.Key_O) before = false;
    }
    // The folder for the pictures of this theme, in the file manager.
    function add() {
        const folder = decodeURIComponent(files.wanted.slice(7));
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && exec xdg-open "$1"', "sh", folder]);
        close();
    }

    IpcHandler {
        target: "switcher"
        function open(what: string): bool { root.start(what === "wallpaper" ? "pictures" : "themes"); return root.open }
        // For tools/check-themes.py.
        function state(): string {
            return Quickshell.env("ARYSHELL_BENCH") !== "1" ? "" : JSON.stringify({ open: root.open, level: root.level, theme: root.t.id, picture: root.pictures[root.pick]?.file, part: root.part, note: root.note, face: root.face, naming: root.naming, draft: root.draft });
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("aryshell theme")) return;
            const what = event.data.split(" ")[2];
            what ? root.other(what) : root.start("themes");
        }
    }
    Binding { target: Themes; property: "held"; value: !!Auth.flow }

    // A game or a film goes fullscreen over it. Opened on top of one, it stays.
    Connections { target: Busy; function onOnChanged() { if (Busy.on) covered.restart(); else covered.stop() } }
    Timer { id: covered; interval: 300; onTriggered: root.close() }

    // ---- by themselves: only on an empty desktop, and never while the owner is choosing
    readonly property bool calm: Windows.bare.includes(Hyprland.focusedMonitor?.name) && !open && !Busy.on && !Busy.popout && !Themes.busy
    readonly property bool wrong: Choice.data.sun && (Sun.up ? "light" : "dark") !== Choice.data.look
    readonly property bool dawn: calm && wrong
    onDawnChanged: if (dawn) Choice.set({ look: Sun.up ? "light" : "dark" })
    property bool due: false
    Timer { interval: 30 * 60000; repeat: true; running: Choice.data.rotate; onTriggered: root.due = true }
    readonly property bool turning: calm && due && Choice.data.rotate
    onTurningChanged: {
        const real = pictures.filter(p => p.file), now = Themes.now.theme;
        if (!turning) return;
        due = false;
        // Not from `draft`: that is what the switcher last looked at.
        const hangs = Choice.data.wallpaper[now] ?? Themes.json(now).picture;
        if (real.length > 1) Choice.set({ wallpaper: Object.assign({}, Choice.data.wallpaper, { [now]: real[(real.findIndex(p => p.file === hangs) + 1) % real.length].file }) });
    }

    // The still of a desktop is taken 2 seconds after it was changed or seen again, once for every choice.
    property var taken: null
    Timer {
        interval: 2000
        repeat: true
        running: root.calm && root.taken !== Themes.now && !Notifs.shown.length
        onTriggered: { camera.of = Themes.now; camera.monitor = Hyprland.focusedMonitor.name; camera.running = true; Busy.ownShare(1000) }
    }
    // Without the pointer, which Hyprland puts away with the next picture it makes, hence two. So only while it rests, and Hyprland itself brings it back.
    Process {
        id: camera
        property var of
        property string monitor
        readonly property string file: root.stillFolder + "/." + of?.theme
        command: ["sh", "-c", `umask 077; mkdir -p "$1"; at=$(hyprctl cursorpos); sleep .3; [ "$at" = "$(hyprctl cursorpos)" ] || exit 1
            case "$(hyprctl -j locked)" in *true*) exit 1;; esac       # it would be a picture of the lock
            hyprctl -q eval 'hl.config({ cursor = { invisible = true } }) hl.timer(function() hl.config({ cursor = { invisible = false } }) end, { timeout = 900, type = "oneshot" })'
            grim -t ppm -s 0.1 -o "$3" - >/dev/null; sleep .4; exec grim -t jpeg -q 90 -o "$3" "$2"`, "sh", root.stillFolder, file, monitor]
        onExited: code => {
            if (code || !root.calm || of !== Themes.now) return;
            root.taken = of;
            Quickshell.execDetached(["mv", file, root.stillFolder + "/" + of.theme + ".jpg"]);
        }
    }
}
