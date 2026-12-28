import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// New notifications: up to three sheets under each other at the top right, 24 pixels from the edges. Flames of an urgent one reach out of it.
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
        implicitWidth: 804 * unit
    implicitHeight: Math.max(1, Math.min((list.y + list.contentHeight + 24) * unit, (screen?.height ?? 1440) - 100 * unit))
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-notices"
    mask: Region { x: Math.floor(20 * root.unit); y: Math.floor(list.y * root.unit); width: Math.ceil(760 * root.unit); height: Math.ceil(list.contentHeight * root.unit) }

    Item {
        width: 804; height: root.height / root.unit
        visible: root.visible      // see Cut.qml
        scale: root.unit
        transformOrigin: Item.TopLeft
        ListView {
            id: list
            x: 20; y: 24
            width: 760
            height: parent.height - y
            interactive: false
            spacing: 24
            model: ScriptModel { values: Notifs.now }
            delegate: Notice { required property var modelData; t: root.t; c: root.c; note: modelData; width: 760 }
            add: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; from: 800; to: 0; duration: 160; easing.type: Easing.OutQuad } }
            remove: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; to: 800; duration: 120; easing.type: Easing.InQuad } }
            displaced: Transition { enabled: Look.motion !== "none"; NumberAnimation { properties: "x,y"; duration: 120; easing.type: Easing.OutQuad } }
        }
    }
}
