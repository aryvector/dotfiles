pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The brightness of a desktop monitor, over its cable. shortcut: the first monitor ddcutil finds; name one when there are two.
Singleton {
    id: root
    property bool here: false       // it answered
    property bool asked: false
    readonly property string note: here ? "" : asked ? "no answer from the monitor" : "checking the monitor"
    property real value: 0         // 0 to 1
    property int most: 100
    property int wanted: -1

    function look() { if (Switches.tools.includes("ddcutil") && !set.running && wanted < 0) get.running = true }
    function put(v) {
        if (!here) return;
        value = Math.max(0.02, Math.min(1, v));   // never quite dark
        wanted = Math.round(value * most);
        later.start();
    }

    Process {
        id: get
        command: ["ddcutil", "--brief", "getvcp", "10"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = /^VCP 10 C (\d+) (\d+)/m.exec(text);
                root.here = !!m && m[2] > 0;
                root.asked = true;
                if (!root.here || root.wanted >= 0) return;
                root.most = Number(m[2]);
                root.value = m[1] / m[2];
            }
        }
    }
    // The monitor takes a third of a second for each: only the latest wish is sent.
    Timer { id: later; interval: 60; onTriggered: if (!set.running && root.wanted >= 0) { set.command = ["ddcutil", "--noverify", "setvcp", "10", root.wanted]; root.wanted = -1; set.running = true } }
    Process { id: set; onExited: if (root.wanted >= 0) later.start(); else get.running = true }
}
