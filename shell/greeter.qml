import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

// The login screen: the lock screen of the theme that was on last, before anybody is logged in. greetd checks the password
// and starts the session. greeter/screen starts this as the user "greeter", with what it needs to know in the environment.
ShellRoot {
    id: root

    readonly property var users: env("USERS").split("\n")
    readonly property var sessions: env("SESSIONS").split("\n").map(line => { const [id, name, desktop, command] = line.split("\t"); return { id, name, desktop, command } })
    readonly property var last: env("LAST").split("\n").filter(line => line)     // "<user> <session>", the last login first
    readonly property var choice: env("CHOICE").split(" ")                       // "<theme> <look>"
    function env(name: string): string { return Quickshell.env("ARYSHELL_" + name) || "" }

    property string user: users.find(name => last[0]?.startsWith(name + " ")) ?? users[0]
    property var session: usual()
    onUserChanged: session = usual()
    function usual(): var {
        const id = last.find(line => line.startsWith(user + " "))?.slice(user.length + 1);
        return sessions.find(s => s.id === id) ?? sessions.find(s => s.id === "hyprland") ?? sessions[0];
    }

    property string secret
    property string message
    property var told: []           // what PAM says besides asking, such as how long an account stays blocked
    property bool asked: false      // PAM wants another answer than the password
    readonly property bool busy: Greetd.state !== GreetdState.Inactive && !asked || rest.running

    settings.watchFiles: false

    LockScreen {
        id: screen
        choice: ({ theme: root.choice[0], light: root.choice[1] === "light" })
        user: root.user
        check: root.check
        message: root.message
        busy: root.busy
        login: true
        over: Component { Strip {} }
        onSecureChanged: if (secure) shown.setText("1")
        onPressed: key => { if (key === Qt.Key_F4) root.nextUser(); else if (key === Qt.Key_F5) root.nextSession() }
    }

    function next(list: var, now: var): var { return list[(list.indexOf(now) + 1) % list.length] }
    function nextUser() {
        if (busy) return;
        if (asked) { asked = false; rest.restart(); Greetd.cancelSession() }
        message = "";
        user = next(users, user);
    }
    function nextSession() { session = next(sessions, session) }

    // An empty try would count as a wrong password.
    function check(text: string): bool {
        if (busy || text === "") return false;
        message = "";
        told = [];
        if (asked) { asked = false; Greetd.respond(text) }
        else { secret = text; Greetd.createSession(user) }
        return true;
    }
    function fail(why: string) {
        secret = "";
        asked = false;
        message = told.join(" ") || why;
        console.log("login:", message);
        rest.restart();
        screen.look();
    }
    // The answer to the end of one try must not be taken for the answer to the next one.
    Timer { id: rest; interval: 200 }
    Timer { interval: 40000; running: root.busy; onTriggered: { Greetd.cancelSession(); root.fail("the login does not answer. ctrl+alt+f2 has a text console") } }

    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (!responseRequired) return root.told.push(message);
            if (root.secret) { const answer = root.secret; root.secret = ""; return Greetd.respond(answer) }
            root.message = [...root.told, message].join(" ");
            root.told = [];
            root.asked = true;
        }
        function onAuthFailure(message) { root.fail(message.includes("pam_authenticate") ? "wrong password" : "the login refused this: " + message) }
        // Quickshell cancels a try that failed, and greetd may answer that with an error too: it is over already.
        function onError(error) { if (Greetd.state !== GreetdState.Inactive) root.fail("the login failed: " + error) }
        function onReadyToLaunch() {
            root.secret = "";
            const { id, desktop, command } = root.session;
            Greetd.launch([command], ["XDG_SESSION_TYPE=wayland", "XDG_SESSION_DESKTOP=" + desktop.split(":")[0], "XDG_CURRENT_DESKTOP=" + desktop], false);
        }
        function onLaunched() {
            memory.setText([root.user + " " + root.session.id, ...root.last.filter(line => !line.startsWith(root.user + " "))].join("\n") + "\n");
            launched.setText("1");
            screen.open();
            Qt.quit();
        }
    }
    component Note: FileView { blockWrites: true; printErrors: false }
    Note { id: memory; path: Quickshell.env("HOME") + "/last" }
    // For greeter/start: the screen is there, and somebody is logged in.
    Note { id: shown; path: Quickshell.env("XDG_RUNTIME_DIR") + "/aryshell-shown" }
    Note { id: launched; path: Quickshell.env("XDG_RUNTIME_DIR") + "/aryshell-launched" }

    // The keys, which can be clicked too. A theme leaves out its own on a login screen.
    component Word: Text { textFormat: Text.PlainText; font { family: "JetBrains Mono"; pixelSize: 17 } }
    component Strip: Item {
        id: strip
        readonly property var t: parent?.t ?? null
        readonly property var c: Object.assign({ bg: "#0e0e0e", fg: "#e8e6df", muted: "#8a8a8a", line: "#2a2a2a" }, t?.dark, root.choice[1] === "light" ? t?.night ?? t?.light : {})
        readonly property real unit: Math.min(width / 2560, height / 1440)
        Rectangle {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 32 * strip.unit }
            width: keys.width + 12; height: keys.height + 12
            transformOrigin: Item.Bottom
            scale: strip.unit
            color: strip.c.bg
            border { width: 1; color: strip.c.line }
            Row {
                id: keys
                x: 6; y: 6
                Repeater {
                    model: [["f1", "sleep", () => screen.run("suspend")],
                        ["f2", "restart", () => screen.ask("reboot"), "reboot"],
                        ["f3", "shut down", () => screen.ask("poweroff"), "poweroff"],
                        ...root.users.length > 1 ? [["f4", "user " + root.user, root.nextUser]] : [],
                        ...root.sessions.length > 1 ? [["f5", root.session.name, root.nextSession]] : []]
                    Rectangle {
                        id: key
                        required property var modelData
                        readonly property bool again: !!modelData[3] && screen.power === modelData[3]
                        width: words.width + 36; height: 44
                        color: mouse.containsMouse || again ? strip.c.fg : "transparent"
                        Row {
                            id: words
                            anchors.centerIn: parent
                            spacing: 10
                            Word { text: key.modelData[0]; color: mouse.containsMouse || key.again ? strip.c.bg : strip.c.muted }
                            Word { text: (key.again ? "again: " : "") + key.modelData[1]; color: mouse.containsMouse || key.again ? strip.c.bg : strip.c.fg }
                        }
                        MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: key.modelData[2]() }
                    }
                }
            }
        }
    }
}
