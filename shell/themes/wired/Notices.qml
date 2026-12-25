import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// New notifications, up to three boxes at the top right: the first hangs from the power line, each next one from the one
// above. Under the mouse the time stands still.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property bool wanted: Notifs.now.length > 0

    onWantedChanged: {
        if (wanted) screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        else if (Notifs.hidden) leaving.stop(); else leaving.restart();
    }
    Timer { id: leaving; interval: 130 }

    visible: wanted || leaving.running
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: Busy.on ? 0 : 64 * unit; right: 24 * unit }
    implicitWidth: 540 * unit
    implicitHeight: Math.max(1, Math.min(list.contentHeight * unit, (screen?.height ?? 1440) - 112 * unit))
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-notices"

    ListView {
        id: list
        width: 540
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        interactive: false
        model: ScriptModel { values: Notifs.now }
        delegate: Notice { required property var modelData; required property int index; t: root.t; c: root.c; note: modelData; width: 540; hung: index > 0 || !Busy.on }
        add: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; from: 564; to: 0; duration: 160; easing.type: Easing.OutQuad } }
        remove: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; to: 564; duration: 120; easing.type: Easing.InQuad } }
        displaced: Transition { enabled: Look.motion !== "none"; NumberAnimation { properties: "x,y"; duration: 120; easing.type: Easing.OutQuad } }
    }
}
