import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: so much of the wedge, in the lower right corner for a second. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: (screen?.height ?? 1440) / 1440
    property bool microphone: false
    readonly property bool off: microphone ? Audio.deaf : Audio.muted

    Connections {
        target: Audio
        function onChanged(ofMicrophone) {
            if (Busy.on) return;
            root.microphone = ofMicrophone;
            if (!root.visible) root.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
            stay.restart();
        }
    }
    Timer { id: stay; interval: 1000 }

    visible: stay.running && !Busy.on
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; right: true }
    margins { bottom: 60 * unit; right: 24 * unit }
    implicitWidth: 432 * unit
    implicitHeight: 82 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle { x: 12; y: 12; width: 420; height: 70; color: root.c.lifted }
        Rectangle {
            width: 420; height: 70
            color: root.c.card
            border { width: 3; color: root.c.slab }
            Anton { id: name; t: root.t; x: 18; anchors.verticalCenter: parent.verticalCenter; text: root.microphone ? "MIC" : "VOL"; color: root.c.fg; font { pixelSize: 36; letterSpacing: 1.5 } }
            Steps { visible: !root.microphone; t: root.t; light: Look.light; x: 92; y: 17; width: 230; value: Audio.volume / 100; off: root.off }
            Anton {
                t: root.t
                anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                text: root.off ? "OFF" : root.microphone ? "ON" : Audio.volume
                color: root.off ? root.c.muted : root.c.fg
                font.pixelSize: 36
            }
        }
    }
}
