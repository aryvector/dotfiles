import QtQuick
import Quickshell.Hyprland
import qs.services

// One window in the switcher: whole and upright, in the strip it wears on the desktop at its true size. Its title has a line
// of its own under it, as wide as the place it has, so it can be read however small the picture is.
Item {
    id: root
    property var t
    property var c
    property var w
    property var cell                       // its place, from layout.js
    property string number
    property string letter
    property bool on: false
    property bool from: false               // the window the owner came from
    property bool capture: false
    property bool still: false              // no new pictures: something is dragged
    property bool carried: false            // and it is this one
    readonly property var app: Apps.of(w)
    readonly property bool floating: !!w?.lastIpcObject.floating
    readonly property alias view: view

    x: cell.x; y: cell.y
    z: on ? 1 : 0
    width: cell.w; height: cell.h

    // Round the choice a chartreuse line, round where you were a double one.
    Rectangle { visible: root.on; x: -12; y: -72; width: parent.width + 24; height: parent.height + 84; color: root.c.acc }
    Repeater {
        model: root.from && !root.on ? [[14, root.c.fg], [11, root.c.bg], [9, root.c.fg]] : []
        Rectangle { required property var modelData; x: -modelData[0]; y: -60 - modelData[0]; width: root.width + 2 * modelData[0]; height: root.height + 60 + 2 * modelData[0]; color: modelData[1] }
    }
    Rectangle { visible: root.on || root.from; x: -6; y: -66; width: parent.width + 12; height: parent.height + 72; color: root.c.bg }
    Rectangle { x: -3; y: -3; width: parent.width + 6; height: parent.height + 6; color: root.on ? root.c.slab : root.c.edge }
    Rectangle { anchors.fill: parent; color: root.c.card }
    Strip {
        t: root.t; c: root.c
        x: -3; y: -63
        width: Math.max(parent.width + 6, Math.min(root.cell.cell, 230))      // the name of a narrow window, too
        on: root.on
        floating: root.floating
        mark: root.number
        name: root.app.name
        title: root.from ? width < 420 ? "here" : "you were here" : ""
        key: root.letter
        seed: 211 * root.number
    }
    Rectangle {
        readonly property string own: Apps.title(root.w) || root.app.name
        x: -3; y: -31
        z: 1
        width: Math.max(parent.width + 6, Math.min(root.cell.cell, words.implicitWidth + 16)); height: 28
        color: root.on ? root.c.slab : root.c.strip
        Mono { id: words; t: root.t; x: 8; width: parent.width - 16; height: 28; text: parent.own; color: root.on ? root.c.onSlab : root.c.fg; font { pixelSize: 17; bold: true } }
    }
    // Room of the row that this window does not fill.
    Rectangle {
        visible: root.cell.cell - root.width > 40 && !root.carried
        x: root.width + 12; y: -35
        width: root.cell.cell - root.width - 12; height: root.height + 38
        color: root.c.bg
        Hatch { anchors.fill: parent; gap: 14; ink: root.t.dark.fade }
        Rectangle {
            visible: root.floating && parent.height > word.width + 20
            anchors.centerIn: parent
            width: 24; height: word.width + 16
            color: root.c.bg
            Mono { id: word; t: root.t; anchors.centerIn: parent; rotation: 90; text: "floating"; color: root.c.fg; font { pixelSize: 18; bold: true } }
        }
    }

    Emblem {
        visible: !view.hasContent
        t: root.t
        w: root.w
        anchors.centerIn: parent
        width: 0.5 * Math.min(root.width, root.height); height: width
    }
    WindowView {
        id: view
        anchors.fill: parent
        w: root.w
        capture: root.capture
        every: root.still ? 0 : root.on ? 33 : 400
        // Text shrunk by more than half loses strokes otherwise.
        layer { enabled: view.hasContent; mipmap: true; smooth: true; textureSize: Qt.size(2 * width, 2 * height) }
        // The window got another size since Hyprland was asked, and the layout takes sizes only from there: ask again.
        onSourceSizeChanged: if (sourceSize.height > 0 && Math.abs(sourceSize.width / sourceSize.height * height / width - 1) > 0.01) Hyprland.refreshToplevels()
    }
}
