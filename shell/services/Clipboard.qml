pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// What was copied last, newest first: texts, and pictures as files in the runtime folder, which is memory and ends with the
// session. Never in a log, and never a password as far as that can be known: not what the copying app marks as one, and
// nothing copied while a password manager is in front. Only what is pinned is written to disk, for the next start.
Singleton {
    id: root
    // An item: { text, picture (a file url or ""), pinned }. The pinned ones first.
    property var items: []
    readonly property string rule: "locking the screen empties this, what is pinned stays"
    readonly property int most: 50
    readonly property int mostPictures: 10
    property bool started: false
    readonly property int longest: 200000    // characters. Not cut: half a text would be a trap when it is pasted.
    readonly property int largest: 20000000  // bytes of a picture
    readonly property string folder: Quickshell.env("XDG_RUNTIME_DIR") + "/aryshell/clips/"
    readonly property string pins: Mode.dir + "/pins/"

    function secret() { return /bitwarden|keepass|1password|proton.?pass|seahorse|kwallet|secrets/i.test(Windows.active?.wayland?.appId || Windows.active?.lastIpcObject.class || "") }
    function add(text) {
        if (!text.trim() || text.length > longest || secret()) return;
        put({ text, picture: "", pinned: false });
    }
    function same(a, b) { return a.picture === b.picture && a.text === b.text }
    function put(item) {
        const old = items.find(other => same(other, item));
        if (old?.pinned) return;
        const others = items.filter(other => other !== old), loose = [item, ...others.filter(other => !other.pinned)];
        const pictures = loose.filter(other => other.picture), kept = loose.slice(0, most).filter(other => !other.picture || pictures.indexOf(other) < mostPictures);
        set([...others.filter(other => other.pinned), ...kept]);
    }
    // The file of a picture goes with it.
    function set(list) {
        const gone = items.filter(item => item.picture && !list.some(other => same(other, item))).map(file);
        items = list;
        if (gone.length) Quickshell.execDetached(["rm", "-f", "--", ...gone]);
    }
    function file(item) { return item.picture.slice(7) }
    function forget() { set(items.filter(item => item.pinned)) }     // all but the pinned
    function remove(item) { if (item.pinned) pin(item); set(items.filter(other => !same(other, item))) }
    // Pins it, or lets it go again.
    function pin(item) {
        const now = Object.assign({}, item, { pinned: !item.pinned }), others = items.filter(other => !same(other, item));
        items = [...others.filter(other => other.pinned), now, ...others.filter(other => !other.pinned)];
        if (item.picture) Quickshell.execDetached(now.pinned ? ["cp", "--", file(item), pins] : ["rm", "-f", "--", pins + file(item).split("/").pop()]);
        pinned.setText(JSON.stringify(items.filter(other => other.pinned).map(other => other.picture ? { picture: file(other).split("/").pop() } : { text: other.text })) + "\n");
    }

    // Back into the clipboard, a text or an item. Through its input, because every program can read the command line of another.
    function copy(what) {
        if (what.picture) return Quickshell.execDetached(["sh", "-c", 'exec wl-copy --type image/png <"$1"', "sh", file(what)]);
        copier.text = what.text ?? what;
        copier.running = true;
    }
    Process {
        id: copier
        property string text
        command: ["wl-copy", "--type", "text/plain"]
        stdinEnabled: true
        onStarted: { write(text); text = ""; stdinEnabled = false }
        onExited: stdinEnabled = true
    }

    // The folders, only for the owner. What a shell before this one had is let go, only the pinned pictures come back.
    Process {
        running: true
        command: ["sh", "-c", 'rm -rf "$1"; mkdir -p "$1" "$2" && chmod 700 "$1" "$2" && cp "$2"*.png "$1" 2>/dev/null; true', "sh", root.folder, root.pins]
        onExited: { root.restore(); watcher.running = true; pictures.running = true }
    }
    function restore() {
        let read = [];
        try { read = JSON.parse(pinned.text()) } catch (e) {}
        if (!Array.isArray(read)) return;
        items = read.map(pin => /^[0-9a-f]{64}\.png$/.test(pin?.picture) ? { text: "", picture: "file://" + folder + pin.picture, pinned: true }
            : typeof pin?.text === "string" && pin.text ? { text: pin.text, picture: "", pinned: true } : null).filter(item => item);
    }
    FileView { id: pinned; path: root.pins + "list.json"; blockLoading: true; blockWrites: true; printErrors: false }

    // Both ask what else is offered: a picture from a browser comes with its address as text, and a table with a picture of it.
    readonly property string offered: 'case "$(wl-paste --list-types)" in *text/plain*|*UTF8_STRING*) kind=text ;; *image/png*) kind=picture ;; *) kind=text ;; esac\n'
    Process {
        id: watcher
        // One line of JSON per text. The app decides how long a text is, so it is cut before it gets here.
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--type", "text", "--watch", "sh", "-c",
            root.offered + `[ "$CLIPBOARD_STATE" = data ] && [ $kind = text ] || { echo '""'; exit; }; { head -c ${4 * root.longest + 4}; cat >/dev/null; } | jq -Rsc .`]
        // The first one is from before the start, when nobody saw which app it came from.
        stdout: SplitParser { onRead: line => { if (root.started) root.add(JSON.parse(line)); root.started = true } }
    }
    Process {
        id: pictures
        // Named after what is in it, so the same picture is there once. A line with the name, when it is whole.
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--type", "image/png", "--watch", "sh", "-c",
            root.offered + `[ "$CLIPBOARD_STATE" = data ] && [ $kind = picture ] || exit; umask 077; new=$(mktemp "$1.XXXXXX") || exit; head -c ${root.largest + 1} >"$new"; cat >/dev/null
            if [ $(stat -c %s "$new") -gt ${root.largest} ]; then rm "$new"; else name=$(sha256sum <"$new" | cut -c1-64).png; mv "$new" "$1$name"; echo "$name"; fi`, "sh", root.folder]
        stdout: SplitParser {
            onRead: name => {
                const item = { text: "", picture: "file://" + root.folder + name, pinned: false };
                if (root.started && !root.secret()) root.put(item); else if (!root.items.some(other => root.same(other, item))) Quickshell.execDetached(["rm", "-f", "--", root.folder + name]);
            }
        }
    }

    IpcHandler {
        target: "clipboard"
        function forget(): void { root.forget() }
        function count(): int { return root.items.length }
    }
}
