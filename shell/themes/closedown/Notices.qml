import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// New notifications, in the upper right corner. They take the mouse where they are and never a key.
PanelWindow {
    id: root
    required property var t
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property var notes: Notifs.shown.slice(0, 3)
    // Not over the prompt for the password, and not over what the owner has just opened.
    readonly property bool hidden: Busy.on || !!Auth.flow || !!Busy.popout || Busy.looking
    readonly property bool wanted: notes.length > 0 && !hidden

    onWantedChanged: if (wanted) screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: wanted
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: 48 * unit; right: 24 * unit }
    implicitWidth: 520 * unit
    implicitHeight: Math.max(1, Math.min(list.contentHeight, 1440 - 100) * unit)
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-notices"

    ListView {
        id: list
        width: 520
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        interactive: false
        // Nothing slides on this card: a new one is there with the next frame.
        model: ScriptModel { values: root.notes }
        delegate: Notice {
            id: notice
            required property var modelData
            t: root.t; c: root.c; light: Look.light
            note: modelData
            Timer {
                interval: notice.note.time
                running: root.wanted && !notice.note.critical && !hover.hovered
                onTriggered: Notifs.leave(notice.note)
            }
        }
        HoverHandler { id: hover }
    }
}
