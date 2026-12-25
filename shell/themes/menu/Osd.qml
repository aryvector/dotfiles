import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// The volume after it changed: in the lower right corner, for a second, and the mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: t.dark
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
    margins { bottom: 28 * unit; right: 28 * unit }
    implicitWidth: 370 * unit
    implicitHeight: 76 * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Item {
        width: 370
        height: 76
        scale: root.unit
        transformOrigin: Item.TopLeft

        Plate {
            x: 28; y: 4
            width: 330; height: 56
            t: root.t
            Display {
                id: name
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                t: root.t
                text: root.microphone ? "mic" : "vol"
                color: root.c.fg
                font.pixelSize: 28
            }
            Rectangle {
                id: track
                visible: !root.microphone
                anchors { left: name.right; leftMargin: 18; right: number.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
                height: 8
                antialiasing: true
                color: root.c.line
                Rectangle {
                    width: parent.width * Math.min(1, Audio.volume / 100)
                    height: parent.height
                    antialiasing: true
                    color: root.off ? root.c.muted : root.c.acc
                }
            }
            Display {
                id: number
                anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                width: 48
                horizontalAlignment: Text.AlignRight
                t: root.t
                text: root.off ? "off" : root.microphone ? "on" : Audio.volume
                color: root.off ? root.c.muted : root.c.fg
                font.pixelSize: 28
            }
        }
    }
}
