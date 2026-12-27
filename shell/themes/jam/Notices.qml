import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// New notes, popped up at the top right. They take the mouse where they are and never a key.
PanelWindow {
    id: root
    required property var t
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
    readonly property var notes: Notifs.now
    // Not over the prompt for the password, and not over what the owner has just opened.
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
    margins { top: (Busy.on ? 24 : 104) * unit; right: 10 * unit }      // the slice begins 10 further in
    implicitWidth: 600 * unit
    mask: Region { x: 26 * root.unit; width: root.width; height: root.height }
    implicitHeight: Math.max(1, Math.min(list.contentHeight, 1440 - 130)) * unit
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-notices"

    ListView {
        id: list
        width: 600
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        spacing: 2
        interactive: false
        model: ScriptModel { values: root.notes }
        delegate: Slip {
            id: slip
            required property var modelData
            t: root.t
            note: modelData
            fresh: true
            Timer {
                interval: slip.note.time
                running: root.wanted && !slip.note.critical && !hover.hovered
                onTriggered: Notifs.leave(slip.note)
            }
        }
        remove: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; to: 600; duration: 120; easing.type: Easing.InQuad } }
        displaced: Transition { enabled: Look.motion !== "none"; NumberAnimation { properties: "x,y"; duration: 120; easing.type: Easing.OutQuad } }
        HoverHandler { id: hover }
    }
}
