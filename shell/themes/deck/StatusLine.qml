import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services
import "map.js" as Map

// The line at the bottom: what the machine is doing, in one word, and its gauges. It keeps its own room, so no window is under it.
PanelWindow {
    id: root
    required property var k
    required property var bar
    required property var front
    required property var team
    property bool shown: true
    readonly property var c: k.c
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000) * 0.75      // 33 of the screen, as the bar

    property bool targeting: false
    readonly property var alarm: Busy.on || Notifs.seen ? null : Notifs.all.find(note => note.critical && !note.read) ?? null
    readonly property string where: {
        const o = front?.lastIpcObject;
        return o?.size ? ` · ${o.fullscreen ? "fullscreen" : o.floating ? "floating" : "tiled"} ${o.size[0]} × ${o.size[1]}` : "";
    }
    readonly property var state: targeting ? ["照準", "targeting", "super held · release to go to the lock"]
        : alarm ? ["警告", "attention", `${alarm.app.toLowerCase()} · ${alarm.title}`]
        : Command.open ? ["待機", "standby", Busy.beside ? "launcher and control panel open · esc closes both" : "launcher open · esc closes it"]
        : front ? ["稼働", "working", Apps.of(front).name.toLowerCase() + where + (team ? ` · ${team.windows.length} on ${Windows.called(team)}` : "")]
        : ["待機", "standby", Media.playing ? "playing " + Media.title.toLowerCase() : Todo.next ? "next: " + Todo.next.what : "nothing needs you"]

    visible: shown
    screen: bar.screen
    anchors { left: true; right: true; bottom: true }
    implicitHeight: 44 * unit
    exclusiveZone: Math.round(44 * unit)
    color: c.bg
    WlrLayershell.namespace: "aryshell-status"

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom") return;
            if (event.data === "aryshell open") root.targeting = true;
            else if (/^aryshell (go|leave)$/.test(event.data)) root.targeting = false;
        }
    }
    // The desktop asks for the numbers while it shows. Beside windows this line does, half as often.
    Timer { interval: 4000; repeat: true; triggeredOnStart: true; running: root.shown && !Windows.bare.length && !Busy.on; onTriggered: Stats.read() }

    // What a click opens stands in config here, and the VPN has a program of its own.
    function open(name) { if (name === "vpn") Hyprland.dispatch('hl.dsp.exec_cmd("mullvad-vpn")'); else Busy.toggle("config") }
    Word { id: tip_; k: root.k; bar: root; above: true; reach: 45 }
    component Readout: Cell { k: root.k; tip: tip_; gap: 26; soft: what !== "vpn"; onOpens: list => root.open(list) }
    // cpu, gpu and memory: the number is a share, the rest is in the word.
    component Gauge: Readout {
        id: gauge
        property string sign
        property real part               // 0 to 1
        property string more
        property bool hot
        mark: ({ here: !isNaN(part), sign, value: String(Math.round(100 * part)), widest: "100", tail: "", word: more, hot, off: false })
        act: () => { Busy.toggle("dashboard"); return true }
        gap: 34
        spacing: 10
        gauge: Seg { k: root.k; cells: 20; pitch: 8; leans: true; value: gauge.part || 0; ink: gauge.hot ? root.c.warn : root.c.acc }
    }

    Item {
        width: root.width / root.unit
        height: 44
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle { width: parent.width; height: 1; color: root.c.line }

        // One word for the state, all of it under the pointer.
        MouseArea {
            id: says
            readonly property string word: `${root.state[1]} · ${root.state[2]}`
            readonly property bool alarm: !!root.alarm && !root.targeting
            x: 24; y: 1
            width: short_.x + short_.width; height: 43
            hoverEnabled: true
            onContainsMouseChanged: tip_.over(says, containsMouse)
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 13; height: 13; color: says.alarm ? root.c.warn : root.c.acc }
            Mono { id: short_; k: root.k; x: 25; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 300, right.x - gauges.width - 24 - 25 - 52); text: root.targeting || says.alarm ? root.state[2] : root.team ? Windows.called(root.team).replace(/^\d+ (?=.)/, "") : root.state[1]; color: says.alarm ? root.c.warn : root.c.fg; font.bold: true }
        }
        Rectangle { x: gauges.x - 9; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 24; color: root.c.edge }
        Row {
            id: gauges
            x: says.x + says.width + 35; y: 1
            height: 43
            Gauge { sign: "cpu"; part: Stats.cpu / 100; hot: Stats.cpuHeat >= 90 || Stats.cpu > 90; more: "cpu" + (isNaN(Stats.cpuHeat) ? "" : ` · ${Math.round(Stats.cpuHeat)}°`) }
            Gauge { sign: "gpu"; part: Stats.gpu / 100; hot: Stats.gpuHeat >= 90; more: "gpu" + (isNaN(Stats.gpuHeat) ? "" : ` · ${Math.round(Stats.gpuHeat)}°`) }
            Gauge { sign: "mem"; part: Stats.memoryAll > 0 ? Stats.memory / Stats.memoryAll : NaN; hot: Stats.memory > 0.93 * Stats.memoryAll; more: `memory · ${Stats.memory.toFixed(1)} of ${Math.floor(Stats.memoryAll)} gb` }
        }
        Row {
            id: right
            anchors { right: parent.right; rightMargin: 11 }
            y: 1; height: 43
            Repeater { model: ["net", "bt", "power", "bat", "vpn"]; Readout { required property string modelData; what: modelData; word: modelData === "net" && Net.online ? `${mark.word} · up ${Net.up} mb/s` : mark.word } }
            Readout { what: "vol"; spacing: 10; gauge: Seg { k: root.k; cells: 20; pitch: 8; leans: true; value: Audio.muted ? 0 : Audio.volume / 100; ink: root.c.acc } }
        }
    }
}
