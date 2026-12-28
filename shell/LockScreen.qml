import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "flood.js" as Flood

// The locked screen itself, for lock.qml and for greeter.qml: it takes the keys, and the Lock.qml of the chosen theme only
// draws. Who checks the password is handed in with `check`. Nothing of core/ is used, so an error there cannot reach it.
Scope {
    id: root

    required property var choice    // { theme, light, twelve, monthFirst, wallpaper }
    required property string user
    required property var check     // (text) => true when it took the text
    property string message
    property bool busy: false       // the password is being checked
    property int notices: 0
    property var player: null
    property bool login: false      // nobody is logged in yet: a theme does not say "locked" then
    property Component over: null   // what lies above the theme and takes the mouse
    property alias secure: lock.secure
    signal pressed(int key)         // a key that means nothing here

    property bool unlocked: false
    property bool caps: false
    property string layout
    property string power           // the key that was pressed once and waits for the second press
    property string complaint       // of systemctl
    onMessageChanged: complaint = ""

    function open() {
        crashFile.setText("0");
        unlocked = true;
        lock.locked = false;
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
            return Object.assign({}, Flood.dress(t, choice.wallpaper), { dir: folder + id + "/", icons: folder + (t.parts?.icons ? id : "menu") + "/icons/", twelve: choice.twelve, monthFirst: choice.monthFirst });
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
            id: surface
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
                    else { root.pressed(event.key); event.accepted = false }
                }
                Keys.onReleased: event => { if (event.key === Qt.Key_CapsLock) root.look(); event.accepted = false }
            }
            Text {
                visible: !look.item?.visible
                anchors.centerIn: parent
                color: "#e8e6df"
                font.pixelSize: 24
                text: (root.login ? "log in  " : "locked  ") + "•".repeat(Math.min(12, field.length)) + "\n" + look.message
            }
            Loader {
                id: look
                property int step: 0
                property var t: null
                readonly property string message: root.busy ? "checking" : root.complaint || root.message
                anchors.fill: parent
                enabled: false             // it draws: no focus, no key, no click
                function next() {
                    t = root.ladder()[step++] ?? null;
                    if (!t) source = "";
                    else setSource(t.dir + "Lock.qml", Object.assign({
                        t: t, light: root.choice.light, user: Qt.binding(() => root.user),
                        typed: Qt.binding(() => field.length), message: Qt.binding(() => look.message),
                        caps: Qt.binding(() => root.caps), layout: Qt.binding(() => root.layout), power: Qt.binding(() => root.power),
                        notices: Qt.binding(() => root.notices), player: Qt.binding(() => root.player)
                    }, root.login ? { login: true } : {}));
                }
                onStatusChanged: if (status === Loader.Error || status === Loader.Ready && !(item instanceof Item)) Qt.callLater(next)
                Component.onCompleted: next()
            }
            Loader { anchors.fill: parent; sourceComponent: root.over; property var t: look.t }
        }
    }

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
    Process { id: systemctl; onExited: code => { if (code) root.complaint = "the system refused" } }

    function look() { keyboard.running = true }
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
}
