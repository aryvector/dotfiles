import QtQuick

// Frame times of a screen that opens and closes, printed when it closes. Only loaded with ARYSHELL_BENCH=1.
Item {
    id: root
    property real openedAt      // ms, when the key reached the shell
    property bool running
    property var stamps: []
    property string state      // printed at the first frame and at the end: did anything move in between?

    Connections {
        target: root.Window.window
        function onFrameSwapped() { 
            if (!root.running) return;
            root.stamps.push(Date.now());
            if (root.stamps.length === 1) console.log("BENCH first", root.state);
         }
    }
    onRunningChanged: {
        if (running) { stamps = []; return }
        console.log("BENCH last", state);
        const line = (name, s) => {
            const gaps = s.slice(1).map((v, i) => v - s[i]);
            return gaps.length ? `${name} ${(1000 * gaps.length / (s[s.length - 1] - s[0])).toFixed(0)} fps, worst ${Math.max(...gaps)} ms` : `${name} -`;
        };
        console.log("BENCH opened", openedAt, "first frame", stamps[0] - openedAt, "ms,", line("entrance", stamps.filter(s => s < openedAt + 360)) + ",", line("all", stamps));
    }
}
