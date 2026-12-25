import QtQuick
import Quickshell.Hyprland
import qs.services

// One window as a koma of the page: whole and upright, its caption under it. The chosen one is the one that moved: its
// edge is red and combs to the right.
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
    readonly property int edge: on ? 6 : 2

    visible: !!w
    x: cell.x; y: cell.y
    width: cell.w; height: cell.h

    Comb { visible: root.on; x: root.width + 6; y: -6; width: 34; height: root.height + 6 + caption.height + 6; seed: 7 + root.index; ink: root.c.acc }
    Rectangle { anchors { fill: parent; margins: -root.edge } color: root.on ? root.c.acc : root.c.muted }
    Rectangle { anchors.fill: parent; color: root.c.card }
    Emblem { visible: !view.hasContent; t: root.t; w: root.w; anchors.centerIn: parent; width: Math.min(160, 0.5 * Math.min(root.width, root.height)); height: width }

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
        x: -root.edge; y: root.height + root.edge
        width: root.width + 2 * root.edge; height: 40 - root.edge / 2
        color: root.on ? root.c.acc : root.c.bg
        readonly property color ink: root.on ? root.t.dark.onAcc : root.c.fg
        Rectangle {
            id: letter
            width: 34; height: parent.height
            color: root.on ? "transparent" : root.c.fg
            Mono { t: root.t; anchors.centerIn: parent; text: "JKLMUIOP"[root.index] ?? ""; color: root.on ? caption.ink : root.c.bg; font { pixelSize: 18; bold: true } }
        }
        Emblem { id: emblem; x: 42; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; t: root.t; w: root.w }
        Mono { id: name; t: root.t; x: 78; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width - x - 8); text: root.app.name.toLowerCase(); color: caption.ink; font.bold: true }
        Serif { t: root.t; anchors { left: name.right; leftMargin: 12; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: Apps.title(root.w); color: root.on ? caption.ink : root.c.muted; font.pixelSize: 18 }
    }
}
