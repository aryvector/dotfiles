import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What the last command did: "do not disturb: on", in the lower right corner for two seconds. The mouse goes through it.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real side: 24 * (screen?.height ?? 1440) / 1440
    readonly property real edge: side + (Busy.on ? 0 : 56 * Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000))     // above the bar
    readonly property real unit: (screen?.height ?? 1440) / 1440 * (Busy.on ? 0.7 : 1)
    readonly property var word: Command.word

    onWordChanged: {
        if (!word) return;
        if (!visible) screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        stay.restart();
    }
    Timer { id: stay; interval: 2000 }

    visible: stay.running
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; right: true }
    margins { bottom: edge; right: side }
    implicitWidth: (plate.width + 10) * unit
    implicitHeight: 90 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Item {
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle { x: 10; y: 10; width: plate.width; height: 79; color: Look.light ? root.c.hot : "#000000" }
        Rectangle {
            id: plate
            width: name.width + says.width + 78; height: 79
            color: root.c.plate
            Dot { id: name; t: root.t; x: 19; height: 79; width: Math.min(implicitWidth, 520); text: root.word?.name ?? ""; color: root.c.onPlate; font.pixelSize: 48 }
            Slab { t: root.t; c: root.c; anchors { left: name.right; leftMargin: 18; right: parent.right; rightMargin: 3 } y: 3; height: 73 }
            Dot { id: says; t: root.t; anchors { left: name.right; leftMargin: 38 } height: 79; width: Math.min(implicitWidth, 800); text: root.word?.says ?? ""; color: root.c.onTape; font.pixelSize: 32 }
        }
    }
}
