import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "wire.js" as Lay

// What comes in along the wire: a plate at its end, in the bar. It covers no window and takes no key.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    property int room: 700
    property real right: 620
    default property alias content: plate.data

    function here() {
        right = Lay.reach.right;
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
    }

    visible: false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: 8 * unit; right: (right + 20) * unit }
    implicitWidth: room * unit
    implicitHeight: 48 * unit
    WlrLayershell.layer: Busy.layer

    Rectangle {
        id: plate
        width: root.room; height: 48
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.c.bg
        border { width: 2; color: root.c.tone }
    }
}
