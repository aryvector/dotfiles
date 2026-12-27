import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// New letters at the top right, below the sea. The whale brings the first one. They take the mouse where they are and never a key.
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
    Timer { id: leaving; interval: 150 }

    visible: wanted || leaving.running
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins.top: 84 * unit
    implicitWidth: 724 * unit          // 24 of them beside the cushions: they come from the edge, and the mouse goes through there
    mask: Region { width: Math.round(700 * root.unit); height: root.height }
    implicitHeight: Math.max(1, Math.min(list.contentHeight, 1440 - 140)) * unit
    WlrLayershell.layer: Busy.layer
    WlrLayershell.namespace: "aryshell-notices"

    ListView {
        id: list
        width: 724
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        spacing: 12
        interactive: false
        model: ScriptModel { values: root.notes }
        delegate: Note {
            id: slip
            required property var modelData
            required property int index
            t: root.t
            note: modelData
            led: index === 0
            Timer {
                interval: slip.note.time
                running: root.wanted && !slip.note.critical && !hover.hovered
                onTriggered: Notifs.leave(slip.note)
            }
        }
        add: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; from: 724; to: 0; duration: 220; easing.type: Easing.OutBack; easing.overshoot: 0.7 } }
        remove: Transition { enabled: Look.motion !== "none"; NumberAnimation { property: "x"; to: 724; duration: 130; easing.type: Easing.InQuad } }
        displaced: Transition { enabled: Look.motion !== "none"; NumberAnimation { properties: "x,y"; duration: 130; easing.type: Easing.OutQuad } }
        HoverHandler { id: hover }
    }
}
