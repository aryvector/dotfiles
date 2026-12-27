import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// New notifications: speech balloons under the running head, the newest speaks for the bell. They take the mouse where
// they are and never a key.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property var notes: Notifs.now
    // Not over the prompt for the password, and not over what the owner has just opened there.
    readonly property bool hidden: Notifs.hidden
    readonly property bool wanted: notes.length > 0 && !hidden

    onWantedChanged: {
        if (wanted) screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        else if (hidden) leaving.stop(); else leaving.restart();
    }
    Timer { id: leaving; interval: 130 }

    visible: wanted || leaving.running
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins.top: 37 * unit
    implicitWidth: 623 * unit
    implicitHeight: Math.min(list.contentHeight + 10, 1440 - 52) * unit
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-notices"
    mask: Region { y: 41 * root.unit; width: root.width; height: root.height - y }

    Item {
        width: 623
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft

        Hour { id: hour; visible: false; s: root.s }
        ListView {
            id: list
            width: 600
            height: parent.height
            interactive: false
            model: ScriptModel { values: root.notes }
            delegate: Notice {
                id: notice
                required property var modelData
                required property int index
                width: 600
                s: root.s
                note: modelData
                tail: index === 0 ? hour.width + 74 : 0
                Timer {
                    interval: notice.note.time
                    running: root.wanted && !notice.note.critical && !hover.hovered
                    onTriggered: Notifs.leave(notice.note)
                }
            }
            // A balloon grows out of its tail.
            add: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "scale"; from: 0.6; to: 1; duration: 140; easing.type: Easing.OutBack } NumberAnimation { property: "x"; from: 160; to: 0; duration: 140; easing.type: Easing.OutQuad } }
            remove: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; to: 640; duration: 120; easing.type: Easing.InQuad } }
            displaced: Transition { enabled: Look.motion !== "none"; NumberAnimation { properties: "x,y"; duration: 120; easing.type: Easing.OutQuad } }
            HoverHandler { id: hover }
        }
    }
}
