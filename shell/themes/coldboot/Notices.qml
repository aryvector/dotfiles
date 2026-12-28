import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// New notifications: up to three message windows under each other at the top right.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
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
    margins { top: 46 * unit; right: 0 }
    implicitWidth: 760 * unit
    implicitHeight: Math.max(1, Math.min((list.y + list.contentHeight + 12) * unit, (screen?.height ?? 1440) - 100 * unit))
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-notices"
    mask: Region { x: Math.floor(16 * root.unit); y: Math.floor(list.y * root.unit); width: Math.ceil(720 * root.unit); height: Math.ceil(list.contentHeight * root.unit) }

    Item {
        width: 760; height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        ListView {
            id: list
            x: 16; y: 26
            width: 720
            height: parent.height - y
            interactive: false
            spacing: 28
            model: ScriptModel { values: Notifs.now }
            delegate: Notice { required property var modelData; t: root.t; c: root.c; note: modelData; width: 720 }
            add: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; from: 760; to: 0; duration: 160; easing.type: Easing.OutQuad } }
            remove: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; to: 760; duration: 120; easing.type: Easing.InQuad } }
            displaced: Transition { enabled: Look.motion !== "none"; NumberAnimation { properties: "x,y"; duration: 120; easing.type: Easing.OutQuad } }
        }
    }
}
