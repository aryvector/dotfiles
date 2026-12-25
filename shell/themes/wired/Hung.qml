import QtQuick
import Quickshell.Hyprland
import qs.services

// One window of the pole, whole and upright, on a line that comes down from the wire. The chosen one is lit and stands
// out from the ground on a hard block.
Item {
    id: root
    required property var t
    required property var c
    required property int index
    required property var cell      // its place, from page.js
    property var w: null            // the window; nothing is drawn without one
    property bool on: false
    property bool capture: false
    property bool still: false      // no new picture
    readonly property var app: Apps.of(w)
    readonly property int edge: on ? 4 : 1

    visible: !!w
    x: cell.x; y: cell.y
    width: cell.w; height: cell.h

    Rectangle { visible: root.on; x: 12; y: 12; width: parent.width + root.edge; height: parent.height + caption.height + root.edge; color: root.c.dim }
    Rectangle { anchors { fill: parent; margins: -root.edge } color: root.on ? root.c.tone : root.c.muted }
    Rectangle { anchors.fill: parent; color: root.c.card }
    Emblem { visible: !view.hasContent; t: root.t; c: root.c; w: root.w; anchors.centerIn: parent; width: 32 * Math.max(1, Math.min(4, Math.floor(Math.min(root.width, root.height) / 64))); height: width }

    WindowView {
        id: view
        anchors.centerIn: parent
        width: root.cell.pw; height: root.cell.ph
        w: root.w; capture: root.capture; every: root.still ? 0 : root.on ? 33 : 400
        // Text shrunk by more than half loses strokes otherwise.
        layer { enabled: view.hasContent; mipmap: true; smooth: true; textureSize: Qt.size(2 * width, 2 * height) }
        // The window got another size since Hyprland was asked.
        onSourceSizeChanged: if (sourceSize.height > 0 && Math.abs(sourceSize.width / sourceSize.height * height / width - 1) > 0.01) Hyprland.refreshToplevels()
    }

    Rectangle {
        id: caption
        readonly property color ink: root.on ? root.c.onAcc : root.c.fg
        x: -root.edge; y: root.height + root.edge
        width: root.width + 2 * root.edge; height: 40 - root.edge
        color: root.on ? root.c.acc : root.c.bg
        border { width: root.on ? 0 : 1; color: root.c.muted }
        Dot { id: letter; t: root.t; x: 14; anchors.verticalCenter: parent.verticalCenter; text: "JKLMUIOP"[root.index] ?? ""; color: root.on ? caption.ink : root.c.acc; font.pixelSize: 32 }
        Mono { id: name; t: root.t; x: 44; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width - x - 8); text: root.app.name.toLowerCase(); color: caption.ink }
        Mono { t: root.t; anchors { left: name.right; leftMargin: 14; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: Apps.title(root.w); color: root.on ? caption.ink : root.c.muted; font.pixelSize: 14 }
    }
}
