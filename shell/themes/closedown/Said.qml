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
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property real edge: 24 * unit + 40 * Math.min(unit, (screen?.width ?? 2560) / 2000)      // above the bar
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
    margins { bottom: edge; right: 24 * unit }
    implicitWidth: (plate.width + 12) * unit
    implicitHeight: 82 * unit
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aryshell-said"
    mask: Region {}

    Item {
        scale: root.unit
        transformOrigin: Item.TopLeft
        Rectangle { x: 12; y: 12; width: plate.width; height: 70; color: root.c.lifted }
        Rectangle {
            id: plate
            width: name.width + says.width + 58; height: 70
            color: root.c.card
            border { width: 3; color: root.c.slab }
            Anton { id: name; t: root.t; x: 18; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 420); text: root.word?.name ?? ""; color: root.c.fg; font { pixelSize: 36; capitalization: Font.AllUppercase; letterSpacing: 1.5 } }
            Mono { id: says; t: root.t; anchors { left: name.right; leftMargin: 20; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 700); text: root.word?.says ?? ""; color: root.c.accText; font { pixelSize: 18; bold: true } }
        }
    }
}
