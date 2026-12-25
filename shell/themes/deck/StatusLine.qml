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
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)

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

    component Word: Mono { k: root.k; anchors.verticalCenter: parent?.verticalCenter }
    component Meter: Item {
        id: meter
        property string label          // none: NetMark
        property real value: NaN       // 0 to 1, no gauge without it
        property string number
        property string unit
        property bool strong: true
        property bool hot: false
        signal clicked(var event)
        signal wheel(var event)
        width: words.width
        height: 43
        Row {
        id: words
        height: 43
        spacing: 10
        Word { visible: text; text: meter.label; color: root.c.muted }
        Loader { active: !meter.label; visible: active; anchors.verticalCenter: parent.verticalCenter; sourceComponent: NetMark { ink: meter.strong ? root.c.fg : root.c.muted; square: Net.kind === "cable" } }
        Seg { visible: !isNaN(meter.value); k: root.k; cells: 10; value: meter.value || 0; ink: meter.hot ? root.c.warn : meter.strong ? root.c.acc : root.c.muted; anchors.verticalCenter: parent.verticalCenter }
        Word { text: meter.number; color: meter.hot ? root.c.warn : meter.strong ? root.c.fg : root.c.muted; font.bold: true }
        Word { visible: text; text: meter.unit; color: root.c.muted }
        }
        MouseArea {
            anchors { fill: parent; leftMargin: -9; rightMargin: -9 }
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: event => meter.clicked(event)
            onWheel: event => { event.accepted = false; meter.wheel(event) }
        }
    }

    Item {
        width: root.width / root.unit
        height: 44
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle { width: parent.width; height: 1; color: root.c.line }

        Row {
            x: 24; y: 1
            height: 43
            spacing: 12
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; color: root.alarm && !root.targeting ? root.c.warn : root.c.acc }
            Jp { k: root.k; anchors.verticalCenter: parent.verticalCenter; text: root.state[0]; color: root.alarm && !root.targeting ? root.c.warn : root.c.accText }
            Word { id: word; text: root.state[1]; font.bold: true; color: root.alarm && !root.targeting ? root.c.warn : root.c.fg }
            Word { text: root.state[2]; color: root.c.muted; width: Math.min(implicitWidth, gauges.x - 40 - x - 24) }
        }

        Rectangle { x: gauges.x - 26; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 32; color: root.c.line }
        Row {
            id: gauges
            x: Math.min(834, right.x - width - 26); y: 1
            spacing: 26
            Meter { visible: !isNaN(Stats.cpu); label: "cpu"; value: Stats.cpu / 100; number: `${Math.round(Stats.cpu)}%`.padStart(4); unit: isNaN(Stats.cpuHeat) ? "" : Math.round(Stats.cpuHeat) + "°"; hot: Stats.cpuHeat >= 90 }
            Meter { visible: !isNaN(Stats.gpu); label: "gpu"; value: Stats.gpu / 100; number: `${Math.round(Stats.gpu)}%`.padStart(4); unit: isNaN(Stats.gpuHeat) ? "" : Math.round(Stats.gpuHeat) + "°"; hot: Stats.gpuHeat >= 90 }
            Meter { visible: Stats.memoryAll > 0; label: "mem"; value: Stats.memory / Stats.memoryAll; number: Stats.memory.toFixed(1); unit: `/ ${Math.floor(Stats.memoryAll)} gb`; hot: Stats.memory > 0.93 * Stats.memoryAll }
            Meter { visible: Net.cards.length > 0; number: Net.online ? "↓" + Net.rate.padStart(5) + " ↑" + Net.up.padStart(5) : "offline"; unit: Net.online ? "mb/s" : ""; strong: Net.online; onClicked: Busy.toggle("config") }
        }
        Row {
            id: right
            anchors { right: parent.right; rightMargin: 24 }
            y: 1
            spacing: 26
            Meter { visible: Idle.awake; label: "awake"; number: "on"; onClicked: Idle.setAwake(false) }
            Meter {
                visible: Vpn.state !== ""
                label: "vpn"
                number: ({ connected: "mullvad", connecting: "…", disconnecting: "…", error: "blocked" })[Vpn.state] ?? "off"
                unit: Vpn.state === "connected" ? Vpn.place : ""
                strong: Vpn.state === "connected"
                hot: Vpn.state === "error"
                // Never switches it off: one wrong click would show the real address.
                onClicked: Vpn.state === "disconnected" ? Vpn.connect() : Hyprland.dispatch('hl.dsp.exec_cmd("mullvad-vpn")')
            }
            Meter {
                visible: !!Audio.speaker
                label: "vol"
                value: Audio.volume / 100
                number: (Audio.muted ? "off" : String(Audio.volume)).padStart(3)
                strong: !Audio.muted
                onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Audio.mute()
                onWheel: event => Audio.wheel(event)
            }
            Meter { visible: Updates.list.length > 0; label: "updates"; number: Updates.list.length; onClicked: Busy.toggle("config") }
            // A click pauses it, a right click opens the rest.
            Meter { visible: Pomodoro.begun; label: Pomodoro.running ? Pomodoro.name : "paused"; number: Pomodoro.time; strong: Pomodoro.running; onClicked: event => event.button === Qt.RightButton ? Busy.toggle("config") : Pomodoro.toggle() }
            Meter { visible: Battery.here; label: Battery.charging ? "bat +" : "bat"; value: Battery.level / 100; number: Battery.level + "%"; hot: Battery.low; onClicked: Busy.toggle("config") }
        }
    }
}
