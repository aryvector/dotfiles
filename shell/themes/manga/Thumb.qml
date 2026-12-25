import QtQuick
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services
import "gfx.js" as Gfx

// A window in the overview: its picture whole and upright, and over it the caption with letter, sticker, name and title.
Item {
    id: root
    required property var s
    required property var w
    property string letter
    property bool on: false
    property bool capture: false     // take its picture
    property bool carried: false
    property bool still: false       // no new pictures: a panel is being dragged
    property real shape: 1           // width to height of the window
    readonly property bool floating: w?.lastIpcObject.floating ?? false
    readonly property int edge: on || carried ? 6 : 3
    readonly property int block: carried ? 16 : on ? 14 : floating ? 8 : 0
    readonly property color ink: on ? s.acc : s.fg
    readonly property var app: Apps.of(w)
    readonly property alias view: view
    readonly property var said: [app.name, w?.title ?? ""].filter((part, i, all) => part && (!i || part.toLowerCase() !== all[0].toLowerCase()))
    readonly property bool narrow: width - (letter ? 44 : 0) < 170      // no room for a name beside the sticker: it stands at the foot

    z: carried ? 3 : on ? 2 : floating ? 1 : 0
    rotation: carried ? -4 : 0

    Lines {
        visible: root.carried
        anchors { right: parent.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        width: 210; height: 120
        path: Gfx.speed; box: Qt.size(600, 200); ink: root.s.fg; opacity: 0.8
    }
    Rectangle { visible: root.block; x: root.block; y: root.block; width: parent.width; height: parent.height; color: root.on ? root.s.fg : root.s.acc }
    Rectangle { anchors { fill: parent; margins: root.on ? -3 : 0 } color: root.ink }
    Rectangle { anchors { fill: parent; margins: root.on ? 3 : 3 } color: root.s.card }

    Rectangle {
        id: caption
        x: 3; y: 3
        width: parent.width - 6; height: 37
        color: root.on ? root.s.acc : root.s.bg
        clip: true
        Rectangle {
            id: key
            visible: root.letter
            width: visible ? 44 : 0; height: parent.height
            color: root.on ? root.s.black : root.s.acc
            Dela { anchors.centerIn: parent; s: root.s; color: root.on ? root.s.acc : root.s.black; font.pixelSize: 25; text: root.letter }
        }
        Sticker { id: sticker; anchors { left: key.right; leftMargin: 6; verticalCenter: parent.verticalCenter } s: root.s; w: root.w; width: 32; height: 32 }
        Mono {
            anchors { left: sticker.right; leftMargin: 7; right: parent.right; rightMargin: 8 }
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            s: root.s
            color: root.on ? root.s.black : root.s.fg
            textFormat: Text.PlainText
            font { pixelSize: 16; bold: true }
            visible: !root.narrow
            text: root.said.join(" · ").replace(/\s+/g, " ")
        }
    }
    Rectangle { x: 3; y: 40; width: parent.width - 6; height: 3; color: root.ink }

    Rectangle {
        visible: root.narrow && root.height > 110
        z: 1
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 3 }
        height: name.height + 8
        color: root.on ? root.s.acc : root.s.bg
        Rectangle { width: parent.width; height: 3; color: root.ink }
        Mono { id: name; x: 6; y: 6; width: parent.width - 10; s: root.s; color: root.on ? root.s.black : root.s.fg; font { pixelSize: 15; bold: true } wrapMode: Text.WrapAnywhere; maximumLineCount: 2; text: root.said[root.said.length - 1].replace(/\s+/g, " ") }
    }

    Item {
        id: room
        x: 3; y: 43
        width: parent.width - 6; height: parent.height - 46
        Dots { anchors.fill: parent; visible: !view.hasContent || view.width < room.width - 8 || view.height < room.height - 8; ink: root.s.line; most: 2.2 }
        WindowView {
            id: view
            anchors.centerIn: parent
            width: Math.min(room.width, room.height * root.shape)
            height: width / root.shape
            w: root.w; capture: root.capture; every: root.still ? 0 : root.on ? 33 : 400
            // Text shrunk by more than half loses strokes otherwise.
            layer { enabled: view.hasContent; mipmap: true; smooth: true; textureSize: Qt.size(2 * width, 2 * height) }
            onSourceSizeChanged: if (sourceSize.height > 0 && Math.abs(sourceSize.width / sourceSize.height * height / width - 1) > 0.01) Hyprland.refreshToplevels()
        }
        Sticker { visible: !view.hasContent; anchors.centerIn: parent; s: root.s; w: root.w; width: 0.6 * Math.min(room.width, room.height); height: width }
    }
}
