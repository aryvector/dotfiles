import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The volume after it changed: a slip of paper at the top right for a second. The thin line is the full scale, the
// heavy one what you hear. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var k: Object.assign({}, t, { c: Object.assign({}, t.dark, t.light) })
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
    anchors { top: true; right: true }
    margins { top: 56 * unit; right: (Notifs.shown.length ? 456 : 16) * unit }      // beside the notifications
    implicitWidth: 300 * unit
    implicitHeight: 64 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-osd"
    mask: Region {}

    Rectangle {
        width: 300
        height: 64
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.k.c.bg
        border { width: 2; color: root.k.c.fg }
        Mono { k: root.k; x: 18; y: 12; text: root.microphone ? "microphone" : "sound"; color: root.k.c.muted; font.pixelSize: 14 }
        Mono {
            k: root.k
            anchors { right: parent.right; rightMargin: 18 }
            y: 10
            text: root.off ? "off" : root.microphone ? "on" : Audio.volume
            font { pixelSize: 18; bold: true }
        }
        Rectangle { x: 18; y: 47; width: 264; height: 1; color: root.k.c.fg }
        Rectangle { x: 18; y: 40; width: 264 * (root.microphone ? !root.off : Math.min(1, Audio.volume / 100)); height: 8; color: root.off ? root.k.c.line : root.k.c.fg }
    }
}
