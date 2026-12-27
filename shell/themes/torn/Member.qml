import QtQuick
import Quickshell.Hyprland
import qs.services

// One window in the switcher: whole and upright, with a plate above it that slid to the right and its title under it that
// slid to the left. Nothing is drawn on the window.
Item {
    id: root
    property var t
    property var c
    property var w
    property var cell                       // its place, from layout.js
    property string letter
    property bool on: false
    property bool from: false               // the window the owner came from
    property bool capture: false
    property bool still: false              // no new pictures: something is dragged
    readonly property var app: Apps.of(w)
    readonly property alias view: view
    readonly property color ink: on ? c.onPlate : c.onTape
    readonly property int seed: 7 * cell.x + 13 * cell.y

    x: cell.x; y: cell.y
    width: cell.w; height: cell.h

    Slab {
        t: root.t; c: root.c
        on: root.on
        x: 12; y: -48
        width: root.cell.cell; height: 48
        Rip { t: root.t; x: -40; y: -3; width: parent.width + 60; from: root.seed; row: root.seed % 7 }
        Emblem { id: sign; t: root.t; app: root.app; x: 6; y: 8; on: root.on }
        Dot { id: name; t: root.t; x: 44; height: 48; width: Math.max(1, Math.min(implicitWidth, parent.width - 86)); text: root.app.name; color: root.ink; font.pixelSize: 16 * text.length > parent.width - 86 ? 22 : 32 }
        Dot { t: root.t; visible: root.on && name.width + 60 < parent.width - 44; anchors.left: name.right; height: 48; text: "_"; color: root.c.onPlateAcid; font.pixelSize: 32 }
        Rectangle {
            visible: root.letter
            anchors { right: parent.right; rightMargin: 6 }
            y: 8
            width: 32; height: 32
            color: root.on ? root.c.onPlate : root.c.tape
            border { width: 2; color: root.ink }
            Dot { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; height: 30; text: root.letter.toLowerCase(); color: root.on ? root.c.plate : root.ink }
        }
    }
    Slab {
        t: root.t; c: root.c
        x: -12; y: root.height
        width: root.cell.cell; height: 36
        clip: true
        Rip { t: root.t; y: 30; width: parent.width; from: root.seed + 700; row: 4 }
        Rectangle { id: tag; visible: root.from; x: 8; y: 10; width: here.implicitWidth + 16; height: 24; color: root.c.plate; Dot { id: here; t: root.t; x: 8; height: 23; text: root.cell.cell > 190 ? "from here" : "here"; color: root.c.onPlate; font.pixelSize: 22 } }
        Dot { t: root.t; x: tag.visible ? tag.width + 18 : 8; y: 9; height: 25; width: Math.max(1, parent.width - x - 8); text: Apps.title(root.w); color: root.on ? root.c.onTape : "#cfcfcf"; font.pixelSize: 22 }
    }

    readonly property int edge: on ? 4 : from ? 3 : 2
    Rectangle { x: 10; y: 10; width: parent.width + root.edge; height: parent.height + root.edge; color: root.on ? root.c.hot : "#000000" }
    Rectangle { anchors { fill: parent; margins: -root.edge } color: root.on || root.from ? root.c.plate : "#000000" }
    Rectangle { anchors.fill: parent; color: "#0d0f10" }

    Emblem { visible: !view.hasContent; t: root.t; w: root.w; anchors.centerIn: parent; width: 16 * Math.max(1, Math.floor(Math.min(root.width, root.height) / 32)); height: width }
    WindowView {
        id: view
        anchors.fill: parent
        w: root.w
        capture: root.capture
        every: root.still ? 0 : root.on ? 33 : 400
        // Text shrunk by more than half loses strokes otherwise.
        layer { enabled: view.hasContent; mipmap: true; smooth: true; textureSize: Qt.size(2 * width, 2 * height) }
        // The window got another size since Hyprland was asked, and the layout takes sizes only from there: ask again.
        onSourceSizeChanged: if (sourceSize.height > 0 && Math.abs(sourceSize.width / sourceSize.height * height / width - 1) > 0.02) Hyprland.refreshToplevels()
    }
}
