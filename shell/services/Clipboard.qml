pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The last texts that were copied, newest first. In memory only, never in a file or a log, and never a password as far
// as that can be known: not what the copying app marks as one, and nothing copied while a password manager is in front.
Singleton {
    id: root
    property var list: []
    readonly property int most: 50
    property bool started: false
    readonly property int longest: 200000    // characters. Not cut: half a text would be a trap when it is pasted.

    function add(text) {
        const id = Windows.active?.wayland?.appId || Windows.active?.lastIpcObject.class || "";
        if (!text.trim() || text.length > longest || /bitwarden|keepass|1password|proton.?pass|seahorse|kwallet|secrets/i.test(id)) return;
        list = [text, ...list.filter(other => other !== text)].slice(0, most);
    }
    function forget() { list = [] }

    // Through its input, because every program can read the command line of another.
    function copy(text) {
        copier.text = text;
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

    Process {
        running: true
        // One line of JSON per text. The app decides how long a text is, so it is cut before it gets here.
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--type", "text", "--watch", "sh", "-c",
            `[ "$CLIPBOARD_STATE" = data ] || { echo '""'; exit; }; { head -c ${4 * root.longest + 4}; cat >/dev/null; } | jq -Rsc .`]
        // The first one is from before the start, when nobody saw which app it came from.
        stdout: SplitParser { onRead: line => { if (root.started) root.add(JSON.parse(line)); root.started = true } }
    }

    IpcHandler {
        target: "clipboard"
        function forget(): void { root.forget() }
        function count(): int { return root.list.length }
    }
}
