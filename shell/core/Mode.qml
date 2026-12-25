pragma Singleton
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/aryshell"
    // "on": the whole shell. "beside": another shell keeps the bar, the notifications, the tray and the password prompt.
    readonly property bool full: mode.text().trim() === "on"

    FileView { id: mode; path: root.dir + "/mode"; blockLoading: true }
}
