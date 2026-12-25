pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The installed games of all launchers, last played first.
Singleton {
    id: root
    property var list: []
    readonly property var counts: ["steam", "heroic", "lutris", "faugus"].reduce((all, launcher) => {   // {"steam": 58}
        const n = list.filter(game => game.launcher === launcher).length;
        return n ? Object.assign(all, { [launcher]: n }) : all;
    }, {})
    readonly property int all: list.length
    property real at: 0

    // Reads them again when the list is older than that.
    function refresh(age) {
        if (read.running || Date.now() - at < age) return;
        at = Date.now();
        read.running = true;
    }

    Process {
        id: read
        command: ["python3", Quickshell.shellPath("services/games.py")]
        stdout: StdioCollector { onStreamFinished: if (text) root.list = JSON.parse(text) }
    }
    // For the count on the empty desktop.
    Timer {
        interval: 600000
        repeat: true
        triggeredOnStart: true
        running: Windows.bare?.length > 0
        onTriggered: root.refresh(interval)
    }
}
