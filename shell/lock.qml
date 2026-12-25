import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pam
import Quickshell.Wayland

// The lock screen, a process of its own: a crash of the shell cannot touch it. This file takes the keys and checks the
// password; the Lock.qml of the chosen theme only draws. Nothing of core/ is used, so an error there cannot reach it.
// If this process dies, Hyprland keeps the session locked and systemd/aryshell-lock.service starts it again.
ShellRoot {
    id: root

    // The two things it needs from core/Choice.qml. Whatever is wrong with the file: the main menu, dark.
    readonly property var choice: {
        let read;
        try { read = JSON.parse(stateFile.text()) } catch (e) {}
        return { theme: typeof read?.theme === "string" ? read.theme : "menu", light: read?.look === "light" };
    }
    property string secret
    property string message
    property var told: []           // what PAM says besides asking, such as how long an account stays blocked
    property bool unlocked: false

    property bool caps: false
    property string layout
    property int notices: 0
    property string power           // the key that was pressed once and waits for the second press

    settings.watchFiles: false

    FileView {
        id: stateFile
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aryshell/state.json"
        blockLoading: true
        printErrors: false
    }
    FontLoader { source: "themes/menu/fonts/JetBrainsMono.ttf" }
    FontLoader { source: "themes/menu/fonts/JetBrainsMono-Bold.ttf" }

    // The drawings to try, best first: the chosen theme, the main menu, and then the plain prompt below. A drawing that
    // takes the whole process down would do so again after every start: the third start leaves out the theme, the fifth
    // the main menu too.
    property var faces: null
    function ladder(): var {
        if (faces) return faces;
        const crashes = parseInt(crashFile.text()) || 0;
        crashFile.setText(String(crashes + 1));
        const ids = crashes > 3 ? [] : crashes > 1 || choice.theme === "menu" ? ["menu"] : [choice.theme, "menu"];
        return faces = ids.map(dress).filter(t => t);
    }
    FileView { id: crashFile; path: Quickshell.env("XDG_RUNTIME_DIR") + "/aryshell-lock-starts"; blockLoading: true; blockWrites: true; printErrors: false }
    Timer { interval: 60000; running: true; onTriggered: crashFile.setText("0") }

    // What a part gets as `t`, as in core/Themes.qml. Null when there is no such theme or it is not built.
    function dress(id: string): var {
        if (!/^[a-z][a-z0-9-]*$/.test(id)) return null;
        const file = reader.createObject(root, { path: Quickshell.shellPath(`themes/${id}/theme.json`) });
        try {
            const t = JSON.parse(file.text()), folder = "file://" + Quickshell.shellPath("themes") + "/";
            if (t.status === "coming") return null;
            for (const name of t.fonts?.files ?? []) font.createObject(root, { source: folder + id + "/" + name });
            return Object.assign({}, t, { dir: folder + id + "/", icons: folder + (t.parts?.icons ? id : "menu") + "/icons/" });
        } catch (e) { return null } finally { file.destroy() }
    }
    Component { id: reader; FileView { blockLoading: true; printErrors: false } }
    Component { id: font; FontLoader {} }

    WlSessionLock {
        id: lock
        locked: true
        // Refused, taken away, or opened by something else than the password: end with an error, so that a new process
        // locks again. Quickshell tells the last two through `secure` only.
        onLockedChanged: if (!locked && !root.unlocked) Qt.exit(1)
        onSecureChanged: if (!secure && !root.unlocked) Qt.exit(1)

        WlSessionLockSurface {
            color: "#0e0e0e"

            // Below the theme and without it if need be: the password works even when nothing is drawn.
            TextInput {
                id: field
                focus: true
                opacity: 0
                echoMode: TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                Component.onCompleted: forceActiveFocus()
                onActiveFocusChanged: if (!activeFocus) Qt.callLater(forceActiveFocus)
                Keys.onShortcutOverride: event => event.accepted = true   // no Shortcut of a theme comes first
                Keys.onPressed: event => {
                    event.accepted = true;
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { if (root.check(text)) clear() }
                    else if (event.key === Qt.Key_Escape) clear();
                    else if (event.key === Qt.Key_F1) root.run("suspend");
                    else if (event.key === Qt.Key_F2) root.ask("reboot");
                    else if (event.key === Qt.Key_F3) root.ask("poweroff");
                    else event.accepted = false;
                }
                Keys.onReleased: event => { if (event.key === Qt.Key_CapsLock) keyboard.running = true; event.accepted = false }
            }
            Text {
                visible: !look.item?.visible
                anchors.centerIn: parent
                color: "#e8e6df"
                font.pixelSize: 24
                text: "locked  " + "•".repeat(Math.min(12, field.length)) + "\n" + root.message
            }
            Loader {
                id: look
                property int step: 0
                anchors.fill: parent
                enabled: false             // it draws: no focus, no key, no click
                function next() {
                    const t = root.ladder()[step++];
                    if (!t) source = "";
                    else setSource(t.dir + "Lock.qml", {
                        t: t, light: root.choice.light, user: Quickshell.env("USER") || "",
                        typed: Qt.binding(() => field.length), message: Qt.binding(() => pam.active ? "checking" : root.message),
                        caps: Qt.binding(() => root.caps), layout: Qt.binding(() => root.layout), power: Qt.binding(() => root.power),
                        notices: Qt.binding(() => root.notices), player: Qt.binding(() => root.player)
                    });
                }
                onStatusChanged: if (status === Loader.Error || status === Loader.Ready && !(item instanceof Item)) Qt.callLater(next)
                Component.onCompleted: next()
            }
        }
    }

    // Only a question: no function here opens the lock.
    IpcHandler {
        target: "lock"
        function secure(): bool { return lock.secure }
    }

    // An empty try would count as a wrong password.
    function check(text: string): bool {
        if (pam.active || text === "") return false;
        secret = text;
        message = "";
        told = [];
        if (!pam.start()) fail("the password check did not start");
        return true;
    }
    function fail(why: string) {
        secret = "";
        message = why;
        keyboard.running = true;
    }

    PamContext {
        id: pam
        config: "login"
        onPamMessage: {
            if (!responseRequired) root.told.push(message);
            else if (root.secret) { const answer = root.secret; root.secret = ""; respond(answer) }
            else { abort(); root.fail("the login asks for more than a password") }
        }
        onCompleted: result => {
            if (result !== PamResult.Success) return root.fail(root.told.join(" ") || "wrong password");
            root.secret = "";
            crashFile.setText("0");
            root.unlocked = true;
            lock.locked = false;
            Qt.quit();
        }
        onError: root.fail("the password check failed")
        onActiveChanged: if (!active) root.secret = ""
    }
    Timer { interval: 30000; running: pam.active; onTriggered: { pam.abort(); root.fail("the password check did not answer") } }

    // Reboot and power off lose open work, so they want the key twice.
    function ask(what: string) {
        if (power === what) run(what);
        else { power = what; forget.restart() }
    }
    function run(what: string) {
        power = "";
        if (!systemctl.running) systemctl.exec(["systemctl", what]);
    }
    Timer { id: forget; interval: 3000; onTriggered: root.power = "" }
    Process { id: systemctl; onExited: code => { if (code) root.message = "the system refused" } }

    Process {
        id: keyboard
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = text ? JSON.parse(text).keyboards : [];
                root.caps = all.some(k => k.capsLock);
                root.layout = (all.find(k => k.main) || all[0])?.active_keymap.toLowerCase() || "";
            }
        }
    }

    // The number only: what a notification says is never asked for.
    Process {
        id: count
        command: ["qs", "-c", "aryshell", "ipc", "call", "shell", "notices"]
        environment: ({ LC_ALL: "C.UTF-8" })     // with another one a warning stands in front of the answer
        stdout: StdioCollector { onStreamFinished: { try { root.notices = JSON.parse(text).unread || 0 } catch (e) { root.notices = 0 } } }
    }
    Timer { interval: 10000; running: true; repeat: true; triggeredOnStart: true; onTriggered: count.running = true }

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values.find(p => p.trackTitle) || null
}
