pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// Locks before the machine sleeps. By itself it does nothing else: a lock or a dark screen after some time without a key
// or the mouse only comes with times in the file "idle". "Stay awake" blocks all three until it is switched off.
Singleton {
    id: root
    property bool full: false      // shell.qml: beside another shell, that one looks after this
    readonly property bool awake: full && awakeFile.text().trim() === "on"
    readonly property string status: !full ? "not in use: aryshell shell on" : !awake ? "off" : keeper.running ? "on" : "on, but the computer can still sleep"
    // The one setting, in seconds: "600 900" locks after 10 minutes and turns the screen off after 15. 0 or no file: never.
    readonly property var times: idleFile.text().trim().split(/\s+/).map(n => Math.max(0, parseInt(n) || 0))
    readonly property int lockAfter: full && !awake && times[0] || 0
    readonly property int darkAfter: full && !awake && times[1] || 0

    function setTimes(lock: int, dark: int) { idleFile.setText(lock + " " + dark + "\n") }
    function setAwake(on: bool) { awakeFile.setText(on ? "on\n" : "off\n") }

    FileView {
        id: idleFile
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aryshell/idle"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    // In the runtime folder: it survives a crash of the shell, and a forgotten one ends with the session.
    FileView { id: awakeFile; path: Quickshell.env("XDG_RUNTIME_DIR") + "/aryshell-awake"; blockLoading: true; blockWrites: true; printErrors: false }

    // cat ends when this process does, however it dies, and the hold with it.
    component Hold: Process {
        required property string what
        required property string mode
        required property string why
        stdinEnabled: true
        command: ["systemd-inhibit", "--what=" + what, "--mode=" + mode, "--who=aryshell", "--why=" + why, "cat"]
    }
    readonly property var lock: [Quickshell.shellPath("../bin/aryshell"), "lock"]

    Hold { id: keeper; running: root.awake; what: "idle:sleep"; mode: "block"; why: "stay awake is on" }

    // Sleep waits, up to 5 seconds, until the screen is locked.
    property bool ready: false
    Hold { running: root.full && !root.ready; what: "sleep"; mode: "delay"; why: "lock the screen first" }
    Process { id: first; command: root.lock; onExited: root.ready = true }
    Process {
        running: root.full
        command: ["setpriv", "--pdeathsig", "TERM", "gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1", "--object-path", "/org/freedesktop/login1"]
        stdout: SplitParser {
            onRead: line => {
                if (line.includes("PrepareForSleep (true")) first.running = true;
                else if (line.includes("PrepareForSleep (false")) root.ready = false;
            }
        }
    }

    // A program that asks to stay awake, such as a video that plays, holds these back.
    LazyLoader {
        active: root.lockAfter > 0
        IdleMonitor { timeout: root.lockAfter; onIsIdleChanged: if (isIdle) Quickshell.execDetached(root.lock) }
    }
    LazyLoader {
        active: root.darkAfter > 0
        IdleMonitor { timeout: root.darkAfter; onIsIdleChanged: Hyprland.dispatch(`hl.dsp.dpms({ action = "${isIdle ? "disable" : "enable"}" })`) }
    }

    IpcHandler {
        target: "awake"
        function on(): string { if (root.full) root.setAwake(true); return root.status }
        function off(): string { if (root.full) root.setAwake(false); return root.status }
        function toggle(): string { if (root.full) root.setAwake(!root.awake); return root.status }
        function status(): string { return root.status }
        // True while something counts the time without a key.
        function watching(): bool { return root.lockAfter > 0 || root.darkAfter > 0 }
    }
}
