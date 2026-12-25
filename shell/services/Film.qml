pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The recording of the screen that `aryshell record` has started. It goes on when the shell starts again.
Singleton {
    id: root
    readonly property real since: Number(file.text().split(" ")[1]) || 0      // ms
    readonly property bool on: since > 0
    property int seconds: 0
    readonly property string time: Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
    function toggle() { Quickshell.execDetached([Quickshell.shellPath("../bin/aryshell"), "record"]) }

    FileView {
        id: file
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/aryshell/record"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: root.on; onTriggered: root.seconds = Math.max(0, Math.round((Date.now() - root.since) / 1000)) }
}
