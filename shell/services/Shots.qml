pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// The last screenshots, the newest first, from the folder `aryshell screenshot` writes to.
Singleton {
    id: root
    property string folder: ""
    // [{ path, url, at (a Date), when: "20 min ago" }]
    readonly property var list: !folder || files.status !== FolderListModel.Ready ? [] : Array.from({ length: Math.min(12, files.count) }, (_, i) => {
        const at = files.get(i, "fileModified");
        return { path: files.get(i, "filePath"), url: String(files.get(i, "fileUrl")), at, when: ago(at) };
    })
    function ago(at) {
        const minutes = Math.floor((clock.date - at) / 60000), day = Qt.formatDate(at, "yyyyMMdd") === Qt.formatDate(clock.date, "yyyyMMdd");
        return minutes < 1 ? "just now" : minutes < 60 ? minutes + " min ago" : day ? "at " + Settings.time(at) : Settings.date(at, "d MMM").toLowerCase();
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: Busy.sheet === "dashboard" }

    property string said: ""       // what was done, for a moment
    onSaidChanged: if (said) fade.restart()
    Timer { id: fade; interval: 3000; onTriggered: root.said = "" }
    function copy(one) { if (one) { Quickshell.execDetached(["sh", "-c", 'exec wl-copy --type image/png <"$1"', "sh", one.path]); said = "copied" } }
    function open(one) { if (one) { Busy.sheet = ""; Quickshell.execDetached(["xdg-open", one.path]) } }
    function show() { if (folder) { Busy.sheet = ""; Quickshell.execDetached(["xdg-open", folder]) } }
    // Into the wastebasket, never away for good.
    function remove(one) { if (one) { Quickshell.execDetached(["gio", "trash", "--", one.path]); said = "in the wastebasket" } }
    signal draw(string path)       // shell.qml opens the window for it
    function drawOn(one) { if (one) { Busy.sheet = ""; draw(one.path) } }

    FolderListModel {
        id: files
        folder: root.folder ? "file://" + root.folder.split("/").map(encodeURIComponent).join("/") : ""
        showDirs: false
        nameFilters: ["*.png"]
        sortField: FolderListModel.Time       // the newest first
    }
    // Asked again each time: the folder may have come with the first screenshot. Without one the list stays empty:
    // an empty name would make it the folder the shell was started in.
    Process {
        running: Busy.sheet === "dashboard"
        command: ["sh", "-c", `p=$(xdg-user-dir PICTURES 2>/dev/null); [ "\${p:-$HOME}" = "$HOME" ] && p=$HOME/Pictures
            for f in "$p/screenshots" "$p/Screenshots"; do [ -d "$f" ] && printf %s "$f" && exit; done`]
        stdout: StdioCollector { onStreamFinished: root.folder = text }
    }
}
