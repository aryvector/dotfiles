import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// New notifications, at the right edge under the bar. They take the mouse where they are and never a key.
PanelWindow {
    id: root
    required property var t
    // Paper by day and by night.
    readonly property var k: Object.assign({}, t, { c: Object.assign({}, t.dark, t.light) })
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
    margins.top: 56 * unit
    implicitWidth: 464 * unit
    implicitHeight: Math.min(list.contentHeight + 4, 1440 - 56 - 60) * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-notices"
    mask: Region { x: 16 * root.unit; width: 432 * root.unit; height: root.height }

    Item {
        width: 464
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft

        ListView {
            id: list
            x: 16
            width: 432
            height: parent.height
            interactive: false
            model: ScriptModel { values: root.notes }
            delegate: Notice {
                id: notice
                required property var modelData
                k: root.k
                note: modelData
                Timer {
                    interval: notice.note.time
                    running: root.wanted && !notice.note.critical && !hover.hovered
                    onTriggered: Notifs.leave(notice.note)
                }
            }
            add: Transition { NumberAnimation { property: "x"; from: 464; to: 0; duration: Look.motion === "none" ? 0 : 140; easing.type: Easing.OutQuad } }
            remove: Transition { NumberAnimation { property: "x"; to: 464; duration: Look.motion === "none" ? 0 : 110; easing.type: Easing.InQuad } }
            displaced: Transition { NumberAnimation { properties: "x,y"; duration: Look.motion === "none" ? 0 : 110; easing.type: Easing.OutQuad } }
            HoverHandler { id: hover }
        }
    }
}
