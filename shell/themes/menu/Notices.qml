import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// New notifications, at the right edge under the bar. They take the mouse where they are and never a key.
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
    margins.top: 76 * unit
    implicitWidth: 620 * unit
    implicitHeight: Math.min(list.contentHeight + 20, 1440 - 76) * unit
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-notices"
    mask: Region { x: 40 * root.unit; width: 550 * root.unit; height: root.height }

    Item {
        width: 620
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft

        ListView {
            id: list
            x: 62
            width: 520
            height: parent.height
            interactive: false
            model: ScriptModel { values: root.notes }
            delegate: Notice {
                id: notice
                required property var modelData
                t: root.s
                note: modelData
                Timer {
                    interval: notice.note.time
                    running: root.wanted && !notice.note.critical && !hover.hovered
                    onTriggered: Notifs.leave(notice.note)
                }
            }
            add: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; from: 600; to: 0; duration: 160; easing.type: Easing.OutQuad } }
            remove: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; to: 600; duration: 120; easing.type: Easing.InQuad } }
            displaced: Transition { enabled: Look.motion !== "none"; NumberAnimation { properties: "x,y"; duration: 120; easing.type: Easing.OutQuad } }
            HoverHandler { id: hover }
        }
    }
}
