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
    property string level: "themes"      // or "pictures", "mix", "which"
    property var draft: Choice.data
    property int sel: 0                  // in entries
    property int pick: 0                 // in pictures
    property int row: 0                  // in rows
    property int chip: 0                 // in the widgets
    property int spot: 0                 // in themes, on the page that switches them on and off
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
    readonly property var faces: ({ gaze: "gaze", loop: "loop line", onair: "on air", lineup: "line-up", tryon: "try it on", cards: "hand of cards" })
    property string visit
    readonly property string face: [visit, Choice.data.face, Themes.json(Themes.now.theme)?.face].find(id => faces[id]) ?? "gaze"
    readonly property var words: ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen"]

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
    // Those the owner goes through. The one that is on is always among them, so there is always one.
    readonly property var mine: themes.filter(t => !off(t))
    function off(t) { return Choice.data.off.includes(t.id) && t.id !== Themes.now.theme }
    readonly property var entries: [...mine.map(t => ({ t })), ...draft.saved.filter(m => mine.some(t => t.id === m.of && t.status !== "coming")).map(m => ({ t: Themes.json(m.of), saved: m }))]
    readonly property var entry: entries[sel] ?? { t: Themes.json("menu") }
    readonly property var t: entry.t
    readonly property bool built: t.status !== "coming"
    // Its place is also its key: among those to go through, in the mix among all that lend a part.
    function number(t) { return String((level === "mix" ? themes : mine).findIndex(other => other.id === t.id) + 1).padStart(2, "0") }

    // A picture of each desktop with the wallpaper it has now, taken when it was last seen: <theme>@<wallpaper>.jpg. Until then the
    // preview that came with the wallpaper, and for a picture of the owner's own the picture itself.
    Files { id: stills; wanted: "file://" + root.stillFolder }
    readonly property string stillFolder: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/aryshell/stills"
    function still(id) { return view(id, pictureOf(id)) }
    function view(id, hung) {
        const shot = `${id}@${hung}.jpg`, i = stills.names.indexOf(shot);
        const own = `${id}/previews/${hung.replace(/\.[^.]+$/, "")}.jpg`, first = !hung || hung === Themes.json(id).picture;
        // `wide` is how many pixels the desktop has in it, 0 for a picture that is no desktop.
        return i < 0 ? { url: Themes.pictures + (first ? id + "/preview.jpg" : previews.includes(own) ? own.split("/").map(encodeURIComponent).join("/") : id + "/" + encodeURIComponent(hung)), when: "", wide: first || previews.includes(own) ? 2560 : 0 }
            : { wide: 2560, url: stills.wanted + "/" + encodeURIComponent(shot), when: Qt.locale("en_US").toString(stills.get(i, "fileModified"), "ddd d MMM").toLowerCase() };
    }

    // The row of 1440 where the eyes of a theme are, with this wallpaper.
    function eyes(id, hung) { const t = Themes.json(id); return t.pictures?.[hung]?.row ?? t.eye ?? 547 }

    // The column of 2560 where the face is, for a face that shows a theme upright.
    function middle(id) {
        const t = Themes.json(id), p = t.pictures?.[pictureOf(id) || t.picture];
        return p?.face ? p.at + p.face : p?.mid ?? t.mid ?? 1280;
    }

    property var previews: []
    // The picture of a cursor. One of the owner's own (tools/apps.py) has its picture beside it.
    function cursorPicture(id, kind) {
        const own = `cursors/${id}-${kind}.png`;
        return previews.includes(own) ? Themes.pictures + own : `${Themes.folder}${id}/preview/cursor${kind ? "-" + kind : ""}.png`;
    }
    Process {
        id: previewed
        running: true
        command: ["sh", "-c", 'cd "$1" && ls -d */previews/*.jpg cursors/*.png', "sh", decodeURIComponent(Themes.pictures.replace("file://", ""))]
        stdout: StdioCollector { onStreamFinished: root.previews = text.split("\n") }
    }

    // How long the theme has been on, as far as this shell knows.
    property date since: new Date()
    readonly property string running: Themes.now.theme
    onRunningChanged: since = new Date()

    // ---- wallpapers
    Files { id: files; wanted: Themes.pictures + (root.open ? root.t.id : Themes.now.theme) }
    Files { id: originals; wanted: files.wanted + "/originals" }
    readonly property var pictures: [...Look.walls(files.names).map(file => {
        const name = file.replace(/\.[^.]+$/, ""), own = originals.names.find(o => o.replace(/\.[^.]+$/, "") === name);
        return { file, name: name.replace(/[-_]+/g, " "), url: files.wanted + "/" + encodeURIComponent(file), eye: root.t.pictures?.[file]?.eye ?? 0.38, before: own ? originals.wanted + "/" + encodeURIComponent(own) : "" };
    }), { file: "", name: "no picture", url: "", eye: 0.38, before: "" }]
    function pictureOf(theme) { return draft.wallpaper[theme] ?? Themes.json(theme).picture ?? "" }
    readonly property int hanging: { const i = pictures.findIndex(p => p.file === pictureOf(t.id)); return i < 0 ? pictures.length - 1 : i }

    // What the strip shows and the arrows choose: "no picture", the last one, only in the large page.
    readonly property int walls: pictures.length - 1
    function hang(i) { if (i !== hanging && pictures[i]) change({ wallpaper: Object.assign({}, draft.wallpaper, { [t.id]: pictures[i].file }) }) }
    function wall(by) { if (walls) hang(hanging === walls ? by > 0 ? 0 : walls - 1 : (hanging + by + walls) % walls); else note = t.name + " has no wallpaper" }
    // The cursors of the theme itself. -1 while it has the one of another theme.
    readonly property var cursors: gives(t, "cursor") ? kinds(t, "cursor") : []
    readonly property int cursor: { const from = giver("cursor"); return from?.id === t.id ? cursors.indexOf(from.kind ?? "") : -1 }
    function point(i) {
        if (cursors.length < (cursor < 0 ? 1 : 2)) return note = t.name + (cursors.length ? " has one cursor" : " has no cursor of its own");
        take("cursor", t.id, cursors[(i + cursors.length) % cursors.length]);
        note = `cursor ${cursor + 1} of ${cursors.length}`;
    }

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
        const [id, kind] = String(draft.mix[t.id]?.[part] ?? "").split(":");
        return kindOf(themes.find(t => t.id === id && gives(t, part)) ?? [t, Themes.json("menu")].find(t => gives(t, part)) ?? null, part, kind);
    }
    // A theme may have more than one cursor: "" is its first, the others stand under `cursors` in its theme.json. In the mix one
    // of those is called samurai:katana.
    function kinds(t, part) { return ["", ...part === "cursor" ? Object.keys(t.cursors ?? {}) : []] }
    function kindOf(t, part, kind) { return kind && kinds(t, part).includes(kind) ? Object.assign({}, t, { kind, parts: Object.assign({}, t.parts, { [part]: t.cursors[kind] }) }) : t }
    // The same theme with the kind that is chosen, for the picture of one theme among all.
    function shown(t, part) { const from = giver(part); return from?.id === t?.id ? from : t }
    // Which of its kinds: "2 of 2", nothing when there is only one.
    function which(t, part) { const all = t ? kinds(t, part) : []; return all.length > 1 ? `${all.indexOf(t.kind ?? "") + 1} of ${all.length}` : "" }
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
    function made(mix) { return [mix.of, ...new Set(Object.values(mix.mix).map(id => id.split(":")[0]))].map(id => Themes.json(id)?.name ?? id).join(" + ") }
    function ownAgain() { change({ mix: Object.assign({}, draft.mix, { [t.id]: {} }) }) }
    function nameIt() { name = ""; naming = true }
    readonly property int light: draft.sun ? 2 : draft.look === "light" ? 1 : 0
    readonly property var motions: ["none", "less", "full"]

    function change(what) { draft = Object.assign({}, draft, what) }
    function take(part, id, kind) {
        const own = Object.assign({}, draft.mix[t.id]);
        if (!id || id === t.id && !kind) delete own[part]; else own[part] = kind ? id + ":" + kind : id;
        change({ mix: Object.assign({}, draft.mix, { [t.id]: own }) });
    }
    // A click on a theme takes its part, one on the theme that has it already takes the next of its kinds.
    function tap(part, id) {
        const from = giver(part), all = from ? kinds(from, part) : [];
        take(part, id, from?.id === id ? all[(all.indexOf(from.kind ?? "") + 1) % all.length] : "");
    }
    function setLight(i) { change([{ look: "dark", sun: false }, { look: "light", sun: false }, { look: Sun.up ? "light" : "dark", sun: true }][i]) }
    function toggle(widget) { change({ hidden: draft.hidden.includes(widget) ? draft.hidden.filter(w => w !== widget) : [...draft.hidden, widget] }) }
    // Left and right in a row of the mix.
    function turn(by) {
        const within = (i, n) => Math.max(0, Math.min(n - 1, i));
        if (part === "light") setLight(within(light + by, 3));
        else if (part === "motion") change({ motion: motions[within(motions.indexOf(draft.motion) + by, 3)] });
        else if (part === "widgets") chip = within(chip + by, t.widgets?.length ?? 0);
        else if (givers.length) {
            const all = [].concat(...givers.map(t => kinds(t, part).map(kind => ({ id: t.id, kind })))), from = giver(part);
            const to = all[within(all.findIndex(k => k.id === from?.id && k.kind === (from.kind ?? "")) + by, all.length)];
            take(part, to.id, to.kind);
        }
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
        if (plain) draft = Object.assign({}, plain, { saved: draft.saved, face: draft.face, rotate: draft.rotate, off: draft.off });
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
        if (i >= 0) choose(i); else note = `${Themes.json(mix.of)?.name ?? mix.of} is switched off`;
    }

    // ---- which themes to go through: kept at once, as a mix is
    readonly property int across: 5      // so many in a row of that page
    property var left: null              // the entry one came from
    function choosing() { settle(); left = entry; spot = Math.max(0, themes.findIndex(other => other.id === t.id)); level = "which" }
    function flip(i) {
        const t = themes[i];
        if (!t) return;
        spot = i;
        if (t.id === Themes.now.theme) return note = t.name + " is on, it stays";
        const all = draft.off.includes(t.id) ? draft.off.filter(id => id !== t.id) : [...draft.off, t.id];
        note = "";
        change({ off: all });
        Choice.set({ off: all });
    }
    function everyone() { change({ off: [] }); Choice.set({ off: [] }) }
    // Back to where one was, or to the theme that is on when that one is off now.
    function whichDone() {
        const same = entries.findIndex(e => e.t.id === left.t.id && e.saved?.name === left.saved?.name);
        level = "themes";
        choose(same < 0 ? mine.findIndex(t => t.id === Themes.now.theme) : same);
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
        settle();
        level = where;
        if (where === "pictures") { if (!walls) files.again(); originals.again(); waiting = 0; pick = Qt.binding(() => root.hanging) }
        row = chip = 0;
    }
    // The folder is read in the background. Arrows that come before its list count from the picture that hangs.
    property int waiting: 0
    function turnTo(by) { const n = pictures.length; pick = ((pick + by) % n + n) % n }
    onWallsChanged: if (walls && waiting) { const by = waiting; waiting = 0; if (level === "pictures") turnTo(by) }
    // The picture that was picked in the large page stays when one goes on from there.
    function settle() { if (level === "pictures") hang(pick) }
    function step(by) {
        if (level === "which") return spot = Math.max(0, Math.min(themes.length - 1, spot + by));
        if (level === "mix") return row = Math.max(0, Math.min(rows.length - 1, row + by));
        settle();
        choose((sel + by + entries.length) % entries.length);
        if (level === "pictures") if (built) enter("pictures"); else level = "themes";
    }
    // What the arrows are for, [up and down, left and right]: the themes along the way they lie on the page, the wallpapers the
    // other way. Only gaze has them one below the other. The large wallpapers of on air lie in a row, those of loop line in two
    // columns, those of the others one below the other. The mix has a part in each row, on air one in each column.
    readonly property var arrows: level === "which" ? ["theme", "theme"]
        : level === "mix" ? face === "onair" ? ["from another theme", "part"] : ["part", "from another theme"]
        : level === "pictures" ? ({ onair: ["theme", "wallpaper"], loop: ["wallpaper", "wallpaper"] })[face] ?? ["wallpaper", "theme"]
        : face === "gaze" ? ["theme", "wallpaper"] : ["wallpaper", "theme"]
    function go(dx, dy) {
        const by = dx || dy, what = arrows[dy ? 0 : 1];
        if (level === "which") { const to = spot + dx + across * dy; if (themes[to]) spot = to }
        else if (what === "theme" || what === "part") step(by);
        // On the dials of on air up is more.
        else if (level === "mix") turn(dy && part !== "light" && part !== "widgets" ? -dy : by);
        else if (level === "themes") wall(by);
        else { const far = face === "loop" && dy ? 2 * dy : by; if (walls) turnTo(far); else waiting += far }
    }
    function back() { if (level === "themes") return close(); if (level === "which") return whichDone(); settle(); level = "themes" }
    function close() { open = leaving = whole = before = naming = false }
    function apply(asCut) {
        if (!built) return note = t.name + " is not built yet";
        settle();
        if (JSON.stringify(draft) === JSON.stringify(Choice.data)) return close();
        cut = !!asCut;
        Choice.set(draft);      // Change.qml closes the switcher when the new theme is there
        if (Themes.now === Choice.data) close();     // nothing on the screen is another
    }
    function start(where) {
        if (open && level === where) return close();
        draft = Choice.data;
        plain = null;
        sel = Math.max(0, mine.findIndex(t => t.id === Themes.now.theme));
        note = "";
        level = "themes";
        stills.again();
        previewed.running = true;
        if (where !== "themes") enter(where);
        open = true;
    }
    function other(which) {
        const all = mine.filter(t => t.status !== "coming" && !Themes.bad.includes(t.id)), i = all.findIndex(t => t.id === Choice.data.theme);
        if (all.length < 2) return open ? note = "no other theme is switched on" : Themes.say(`${all[0].name} is the only theme that is switched on`, 1);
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
        // The top row by its place, as Hyprland's own keys: on AZERTY it types other signs.
        const code = event.nativeScanCode, digit = code >= 10 && code <= 20 ? code - 10 : "1234567890".indexOf(event.text || " ");
        if (level === "which" && ![Qt.Key_Up, Qt.Key_Down, Qt.Key_Left, Qt.Key_Right].includes(k)) {
            if ([Qt.Key_Escape, Qt.Key_Backspace, Qt.Key_T].includes(k)) back();
            else if ([Qt.Key_Space, Qt.Key_Return, Qt.Key_Enter].includes(k)) flip(spot);
            else if (k === Qt.Key_A) everyone();
            else if (digit >= 0) flip(digit);
            return;
        }
        if (k === Qt.Key_Space && !(level === "mix")) { if (!event.isAutoRepeat) whole = true; return }
        if (k === Qt.Key_O && level === "pictures") { if (!event.isAutoRepeat) before = true; return }
        switch (k) {
        case Qt.Key_Up: return go(0, -1);
        case Qt.Key_Down: return go(0, 1);
        case Qt.Key_Right: return go(1, 0);
        case Qt.Key_Left: return go(-1, 0);
        case Qt.Key_Return: case Qt.Key_Enter: return apply(shift);
        case Qt.Key_Escape: return level === "mix" ? back() : close();
        case Qt.Key_W: return level === "pictures" ? back() : enter("pictures");
        case Qt.Key_C: return point(cursor + 1);
        case Qt.Key_L: return setLight(draft.look === "light" ? 0 : 1);
        case Qt.Key_M: return level === "mix" ? back() : enter("mix");
        case Qt.Key_Backspace:
            if (level !== "mix") return back();
            if (shift) return ownAgain();
            return part === "light" ? setLight(0) : part === "motion" ? change({ motion: "full" }) : part === "widgets" ? change({ hidden: [] }) : take(part, "");
        case Qt.Key_Space: return part === "widgets" ? toggle(t.widgets[chip]) : turn(1);
        case Qt.Key_R: return other("random");
        case Qt.Key_T: return choosing();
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
            return Quickshell.env("ARYSHELL_BENCH") !== "1" ? "" : JSON.stringify({ open: root.open, level: root.level, theme: root.t.id, picture: root.pictures[root.pick]?.file, part: root.part, note: root.note, cursor: root.cursor, face: root.face, naming: root.naming, mine: root.mine.map(t => t.id), spot: root.themes[root.spot]?.id, draft: root.draft });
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
    readonly property bool calm: Windows.bare.includes(Hyprland.focusedMonitor?.name) && !open && !Busy.on && !Busy.popout && !Busy.looking && !Themes.busy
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
    // A floating window leaves the desktop in view, but it has no place in its picture.
    readonly property bool alone: calm && !Hyprland.toplevels.values.some(w => w.workspace && w.workspace === Hyprland.focusedMonitor?.activeWorkspace)
    onAloneChanged: if (!alone) camera.spoilt = true
    // One from before an update shows a theme that looks different now. Then the preview is better until the desktop is seen again.
    Process {
        running: true
        command: ["sh", "-c", `cd "$1" && for s in *.jpg; do [ "$s" != "\${s#*@}" ] && [ -z "$(find "$2/\${s%%@*}" -name '*.qml' -newer "$s" -print -quit 2>/dev/null)" ] || rm -f "$s"; done`,
            "sh", root.stillFolder, Quickshell.shellPath("themes")]
        onExited: stills.again()
    }
    Timer {
        interval: 2000
        repeat: true
        running: root.alone && root.taken !== Themes.now && !Notifs.shown.length
        onTriggered: { camera.of = Themes.now; camera.monitor = Hyprland.focusedMonitor.name; camera.spoilt = false; camera.running = true; Busy.ownShare(1000) }
    }
    // Without the pointer, which Hyprland puts away with the next picture it makes, hence two. So only while it rests, and Hyprland itself brings it back.
    Process {
        id: camera
        property var of
        property string monitor
        property bool spoilt       // the owner went to a window and came back meanwhile: it may slide through the picture
        readonly property string file: root.stillFolder + "/." + of?.theme
        command: ["sh", "-c", `umask 077; mkdir -p "$1"; at=$(hyprctl cursorpos); sleep .3; [ "$at" = "$(hyprctl cursorpos)" ] || exit 1
            case "$(hyprctl -j locked)" in *true*) exit 1;; esac       # it would be a picture of the lock
            hyprctl -q eval 'hl.config({ cursor = { invisible = true } }) hl.timer(function() hl.config({ cursor = { invisible = false } }) end, { timeout = 900, type = "oneshot" })'
            grim -t ppm -s 0.1 -o "$3" - >/dev/null; sleep .4; exec grim -t jpeg -q 90 -o "$3" "$2"`, "sh", root.stillFolder, file, monitor]
        onExited: code => {
            if (code || spoilt || !root.alone || of !== Themes.now) return;
            root.taken = of;
            // One for each theme, the last: they are large.
            Quickshell.execDetached(["sh", "-c", 'rm -f "$1/$2"@*.jpg; mv "$1/.$2" "$1/$2@$3.jpg"', "sh", root.stillFolder, of.theme, of.wallpaper[of.theme] ?? Themes.json(of.theme).picture ?? ""]);
        }
    }
}
