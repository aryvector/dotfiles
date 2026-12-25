import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// New slips, tucked in at the right edge. They take the mouse where they are and never a key.
PanelWindow {
    id: root
    required property var t
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property var notes: Notifs.shown.slice(0, 3)
    // Not over the prompt for the password, and not over what the owner has just opened.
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
    margins.top: 60 * unit
    implicitWidth: 600 * unit
    implicitHeight: Math.max(1, Math.min(list.contentHeight, 1440 - 130)) * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aryshell-notices"

    ListView {
        id: list
        width: 600
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        spacing: 12
        interactive: false
        model: ScriptModel { values: root.notes }
        delegate: Slip {
            id: slip
            required property var modelData
            t: root.t
            note: modelData
            Timer {
                interval: slip.note.time
                running: root.wanted && !slip.note.critical && !hover.hovered
                onTriggered: Notifs.leave(slip.note)
            }
        }
        add: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; from: 600; to: 0; duration: 160; easing.type: Easing.OutQuad } }
        remove: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; to: 600; duration: 120; easing.type: Easing.InQuad } }
        displaced: Transition { enabled: Look.motion !== "none"; NumberAnimation { properties: "x,y"; duration: 120; easing.type: Easing.OutQuad } }
        HoverHandler { id: hover }
    }
}
