import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "places.js" as Places

// A plate of paper that slips into the bar, between the windows and the meters. It covers no window and takes no key.
PanelWindow {
    id: root
    required property var t
    // The plate is the other field of the bar: paper by night, ink by day.
    readonly property var c: Look.light ? t.dark : Object.assign({}, t.dark, t.light)
    readonly property color red: (Look.light ? t.light : t.dark).acc
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property real wide: (screen?.width ?? 2560) / unit
    readonly property real from: Places.middle(Windows.teams.filter(team => team.id < 1 || team.id > 9).length, Windows.teams[Windows.current]?.windows.length || Math.min(Places.AWAY, Windows.teams.reduce((n, team) => n + team.windows.length, 0)))
    readonly property real room: Math.max(560, wide - end - from)
    property real end: 566
    default property alias content: plate.data

    function here() { end = Places.meters.end; screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0] }

    visible: false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; left: true }
    margins { bottom: 8 * unit; left: Math.min(from, wide - room) * unit }
    implicitWidth: room * unit
    implicitHeight: 48 * unit
    WlrLayershell.layer: WlrLayer.Top

    Rectangle {
        id: plate
        width: root.room; height: 48
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.c.bg
    }
}
