import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: over the status line in the lower right corner, for a second, and the mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var k: Object.assign({}, t, { c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark })
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property real size: unit * (Busy.on ? 0.7 : 1)      // small over a film
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted

    Connections {
        target: Audio
        function onChanged(ofMicrophone) {
            if (!Audio.shows) return;
            root.microphone = ofMicrophone;
            if (!root.visible) root.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
            stay.restart();
        }
    }
    Timer { id: stay; interval: Audio.stay }

    visible: stay.running && Audio.shows
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; right: true }
    margins { bottom: (Busy.on ? 24 : 68) * unit; right: 24 * unit }
    implicitWidth: 420 * size
    implicitHeight: 72 * size
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Rectangle {
        width: 420
        height: 72
        scale: root.size
        transformOrigin: Item.TopLeft
        color: root.k.c.bg
        border { width: 1; color: root.k.c.edge }
        Bracket { anchors.fill: parent; ink: root.off ? root.k.c.muted : root.k.c.acc; arm: 16; thick: 2 }
        Mono { k: root.k; x: 24; anchors.verticalCenter: parent.verticalCenter; text: root.microphone ? "mic" : "vol"; color: root.k.c.muted; font.pixelSize: 16 }
        Seg {
            visible: !root.microphone
            k: root.k
            x: 72
            anchors.verticalCenter: parent.verticalCenter
            height: 20
            cells: 20
            value: Audio.volume / 100
            ink: root.off ? root.k.c.muted : root.k.c.acc
        }
        Mono { visible: root.microphone; k: root.k; x: 72; anchors.verticalCenter: parent.verticalCenter; text: root.off ? "muted" : "live"; font.pixelSize: 16 }
        Mono {
            k: root.k
            anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
            text: root.off ? "off" : root.microphone ? "on" : Audio.volume + "%"
            color: root.off ? root.k.c.muted : root.k.c.fg
            font { pixelSize: 24; bold: true }
        }
    }
}
