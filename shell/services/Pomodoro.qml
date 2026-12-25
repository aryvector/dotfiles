pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// 25 minutes of work, then 5 of rest. It ends with a notification and starts nothing by itself.
Singleton {
    id: root
    readonly property int work: 25 * 60
    readonly property int rest: 5 * 60
    property bool resting: false
    property bool running: false
    property int left: work        // seconds
    property real end              // when it is over, in ms: right even after the computer slept
    readonly property string time: String(Math.floor(left / 60)).padStart(2, "0") + ":" + String(left % 60).padStart(2, "0")
    readonly property int today: {
        const [day, n] = file.text().trim().split(" ");
        return day === Qt.formatDate(clock.date, "yyyy-MM-dd") ? Number(n) : 0;
    }

    function toggle() {
        if (!running) end = Date.now() + left * 1000;
        running = !running;
    }
    function reset() { running = false; resting = false; left = work }
    function over() {
        running = false;
        if (!resting) file.setText(Qt.formatDate(new Date(), "yyyy-MM-dd") + " " + (today + 1) + "\n");
        Quickshell.execDetached(["notify-send", "-a", "focus", resting ? "The break is over" : "25 minutes done", resting ? "Start the next one when you like." : "Take 5."]);
        resting = !resting;
        left = resting ? rest : work;
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.running
        onTriggered: { root.left = Math.max(0, Math.round((root.end - Date.now()) / 1000)); if (!root.left) root.over() }
    }
    SystemClock { id: clock; precision: SystemClock.Hours }
    FileView { id: file; path: Mode.dir + "/focus"; blockLoading: true; printErrors: false }
}
