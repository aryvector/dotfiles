import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// New notifications, up to three of her text boxes under each other at the top right. The woman of the scene that hangs stands
// up behind the first and reads it out.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property bool wanted: Notifs.now.length > 0
    readonly property var scene: t.pictures[decodeURIComponent(Look.picture("mix")).split("/").pop()] ?? t.pictures[t.picture]

    onWantedChanged: {
        if (wanted) screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        else if (Notifs.hidden) leaving.stop(); else leaving.restart();
    }
    Timer { id: leaving; interval: 130 }

    visible: wanted || leaving.running
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: 34 * unit; right: 0 }
    implicitWidth: 900 * unit
    implicitHeight: Math.max(1, Math.min((list.y + list.contentHeight + 40) * unit, (screen?.height ?? 1440) - 60 * unit))
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-notices"
    mask: Region { x: 0; y: Math.floor((list.y - 36) * root.unit); width: root.width; height: Math.max(0, root.height - y) }

    Item {
        width: 900; height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        // She stands behind the first box, so she ends where it begins.
        Item {
            width: 900; height: list.y + 40
            clip: true
            Image {
                id: her
                visible: status === Image.Ready
                source: root.wanted || leaving.running ? `${Themes.pictures}mix/small/${root.scene.her[Look.light ? 1 : 0]}.png` : ""
                x: 860 - width; y: 12
                width: 2 * implicitWidth; height: 2 * implicitHeight
                smooth: false
            }
        }
        ListView {
            id: list
            x: 40; y: her.visible ? 262 : 56
            width: 820
            height: parent.height - y
            interactive: false
            spacing: 60
            model: ScriptModel { values: Notifs.now }
            delegate: Notice { required property var modelData; t: root.t; c: root.c; note: modelData; width: 820 }
            add: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; from: 880; to: 0; duration: 160; easing.type: Easing.OutQuad } }
            remove: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; to: 880; duration: 120; easing.type: Easing.InQuad } }
            displaced: Transition { enabled: Look.motion !== "none"; NumberAnimation { properties: "x,y"; duration: 120; easing.type: Easing.OutQuad } }
        }
    }
}
