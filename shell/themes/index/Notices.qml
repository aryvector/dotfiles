import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "skin.js" as Skin

// New notifications, under the right end of the bar, the newest first. They take the mouse where they are and never a key.
PanelWindow {
    id: root
    required property var t
    readonly property var s: Skin.of(t, Look.light)
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property var notes: Notifs.shown.slice(0, 3)
    // Not over the prompt for the password, and not over what the owner has just opened there.
    readonly property bool hidden: Busy.on || !!Auth.flow || !!Busy.popout || Busy.looking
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
    margins.top: 64 * unit
    implicitWidth: 554 * unit      // to the edge, so that one thrown away leaves the screen
    implicitHeight: Math.min(list.contentHeight + 10, 1440 - 130) * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-notices"
    mask: Region { width: 540 * root.unit; height: root.height }

    Item {
        width: 540
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        // The page around them, as around a floating window.
        Rectangle { width: parent.width; height: Math.min(parent.height, list.contentHeight + 10); color: root.s.bg }
        ListView {
            id: list
            x: 10; y: 10
            width: 520
            height: parent.height - 10
            interactive: false
            model: ScriptModel { values: root.notes }
            delegate: Notice {
                id: notice
                required property var modelData
                width: 520
                s: root.s
                note: modelData
                Timer {
                    interval: notice.note.time
                    running: root.wanted && !notice.note.critical && !hover.hovered
                    onTriggered: Notifs.leave(notice.note)
                }
            }
            add: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; from: 90; to: 0; duration: 120; easing.type: Easing.OutQuad } }
            remove: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; to: 560; duration: 110; easing.type: Easing.InQuad } }
            displaced: Transition { enabled: Look.motion !== "none"; NumberAnimation { properties: "x,y"; duration: 110; easing.type: Easing.OutQuad } }
            HoverHandler { id: hover }
        }
    }
}
