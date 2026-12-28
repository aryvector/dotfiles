import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pam

// The lock screen, a process of its own: a crash of the shell cannot touch it. LockScreen.qml has the screen and the keys,
// this file checks the password. Nothing of core/ is used, so an error there cannot reach it.
// If this process dies, Hyprland keeps the session locked and systemd/aryshell-lock.service starts it again.
ShellRoot {
    id: root

    property string secret
    property string message
    property var told: []           // what PAM says besides asking, such as how long an account stays blocked
    property int notices: 0

    settings.watchFiles: false

    readonly property var playing: Mpris.players.values.find(p => p.isPlaying) || null
    property string last           // the song stays when it is paused here
    onPlayingChanged: if (playing) last = playing.dbusName
    readonly property var player: playing || Mpris.players.values.find(p => p.dbusName === last) || Mpris.players.values.find(p => p.trackTitle) || null

    FileView {
        id: stateFile
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aryshell/state.json"
        blockLoading: true
        printErrors: false
    }

    LockScreen {
        id: screen
        // What it needs from core/Choice.qml. Whatever is wrong with the file: the main menu, dark.
        choice: {
            let read;
            try { read = JSON.parse(stateFile.text()) } catch (e) {}
            return { theme: typeof read?.theme === "string" ? read.theme : "menu", light: read?.look === "light", twelve: read?.hours === "12", monthFirst: read?.dates === "month", wallpaper: read?.wallpaper?.[read?.theme] ?? "" };
        }
        user: Quickshell.env("USER") || ""
        check: root.check
        message: root.message
        busy: pam.active
        notices: root.notices
        player: root.player
        onPressed: key => {
            if (key === Qt.Key_F4) { if (root.player?.canTogglePlaying) root.player.togglePlaying() }
            else if (key === Qt.Key_F5) { if (root.player?.canGoNext) root.player.next() }
        }
    }

    // Only a question: no function here opens the lock.
    IpcHandler {
        target: "lock"
        function secure(): bool { return screen.secure }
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
        screen.look();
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
            screen.open();
            Qt.quit();
        }
        onError: root.fail("the password check failed")
        onActiveChanged: if (!active) root.secret = ""
    }
    Timer { interval: 30000; running: pam.active; onTriggered: { pam.abort(); root.fail("the password check did not answer") } }

    // The number only: what a notification says is never asked for.
    Process {
        id: count
        command: ["qs", "-c", "aryshell", "ipc", "call", "shell", "notices"]
        environment: ({ LC_ALL: "C.UTF-8" })     // with another one a warning stands in front of the answer
        stdout: StdioCollector { onStreamFinished: { try { root.notices = JSON.parse(text).unread || 0 } catch (e) { root.notices = 0 } } }
    }
    Timer { interval: 10000; running: true; repeat: true; triggeredOnStart: true; onTriggered: count.running = true }
}
