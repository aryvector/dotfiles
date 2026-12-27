import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The window of the theme switcher. It owns the keys and the wheel; a face (Gaze, Loop, OnAir, LineUp, TryOn or Cards) only draws.
// Sizes are in units of 1/1440 of the screen height, on a sheet 2560 wide.
PanelWindow {
    id: root
    readonly property real unit: (screen?.height ?? 1440) / 1440
    property string face: Switch.face
    property real openedAt: Date.now()

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { left: true; right: true; top: true; bottom: true }
    color: ({ gaze: "#000000", lineup: "#070607", cards: "#0e0b19" })[face] ?? "#0e0e0e"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aryshell-switcher"
    Component.onCompleted: {
        if (Busy.popout) Busy.popout.visible = false;
        Busy.popout = root;
    }
    Component.onDestruction: {
        face = Switch.face;     // no longer bound: another face must not show in the last frame
        visible = false;        // first, or the shader of on air makes it draw once more without its content
        Switch.visit = "";
        if (Busy.popout === root) Busy.popout = null;
    }
    // Another screen of ours was opened.
    onVisibleChanged: if (!visible) Switch.close()

    Loader {
        active: Quickshell.env("ARYSHELL_BENCH") === "1"
        sourceComponent: FrameLog { openedAt: root.openedAt; running: true; Component.onDestruction: running = false }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        property real turned: 0
        onClicked: Switch.back()
        // A touchpad sends many small steps.
        onWheel: event => { turned += event.angleDelta.y; if (Math.abs(turned) >= 120) { Switch.step(turned < 0 ? 1 : -1); turned = 0 } }
    }

    Item {
        id: sheet
        width: root.width / root.unit; height: 1440
        scale: root.unit; transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => { event.accepted = true; Switch.key(event) }
        Keys.onReleased: event => { event.accepted = true; Switch.released(event) }

        // The last three have no page of their own for the large wallpapers and the mix: those of gaze stand there.
        Loader { anchors.fill: parent; source: Switch.level === "which" ? "Which.qml" : (Switch.level === "themes" ? { lineup: "LineUp.qml", tryon: "TryOn.qml", cards: "Cards.qml" } : {})[root.face] ?? ({ loop: "Loop.qml", onair: "OnAir.qml" })[root.face] ?? "Gaze.qml" }

        // ---- the whole desktop while Space is held, the picture as it was while o is
        Rectangle {
            visible: large.source.toString() !== ""
            anchors.fill: parent
            color: Switch.t.dark?.bg ?? "#0e0e0e"
            Image {
                id: large
                readonly property var p: Switch.pictures[Switch.pick]
                anchors.fill: parent
                cache: false
                fillMode: Switch.level === "themes" ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                source: Switch.before ? p?.before ?? "" : !Switch.whole ? "" : Switch.level === "themes" ? Switch.still(Switch.t.id).url : p?.url ?? ""
            }
        }
    }
}
