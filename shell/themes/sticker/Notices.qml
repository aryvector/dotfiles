import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// New notes, stuck on at the top right. They take the mouse where they are and never a key.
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
    // The first card stands 24 under the bar: blink looks over its edge.
    anchors { top: true; right: true }
    margins.top: 76 * unit
    implicitWidth: 590 * unit          // 24 of them beside the cards: they come from the edge, and the mouse goes through there
    mask: Region { width: Math.round(574 * root.unit); height: root.height }
    implicitHeight: Math.max(1, Math.min(list.contentHeight, 1440 - 130)) * unit
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-notices"

    ListView {
        id: list
        width: 590
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        spacing: 4
        interactive: false
        model: ScriptModel { values: root.notes }
        delegate: Note {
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
        add: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; from: 590; to: 0; duration: 160; easing.type: Easing.OutQuad } }
        remove: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; to: 590; duration: 120; easing.type: Easing.InQuad } }
        displaced: Transition { enabled: Look.motion !== "none"; NumberAnimation { properties: "x,y"; duration: 120; easing.type: Easing.OutQuad } }
        HoverHandler { id: hover }
    }
}
