import QtQuick
import qs.services
import "layout.js" as Layout

// The plate above a tiled window: its sign, the letter that Super opens the app with, its name and its title. White for
// the window in use. It slid a little to the right of its window. Drawn at true size, 36 high.
Item {
    id: root
    property var t
    property var c
    property bool light: false
    property bool on: false
    property var w: null
    property int seed: 300                  // which part of the tape it is on
    readonly property var app: Apps.of(w)
    readonly property string letter: (Layout.LETTER[app.emblem] ?? "").toLowerCase()
    readonly property color ink: on ? c.onPlate : c.onTape
    height: 36

    Slab { t: root.t; c: root.c; on: root.on; anchors.fill: parent }
    Rip { t: root.t; dark: root.light; x: -50; y: -3; width: parent.width - 10; from: root.seed; row: root.seed % 7 }
    Row {
        x: 8
        height: parent.height
        spacing: 10
        Emblem { t: root.t; app: root.app; anchors.verticalCenter: parent.verticalCenter; on: root.on !== root.light }
        Rectangle {
            visible: root.letter
            anchors.verticalCenter: parent.verticalCenter
            width: 28; height: 28
            color: root.on ? root.c.onPlate : "transparent"
            border { width: 2; color: root.ink }
            Dot { t: root.t; anchors.horizontalCenter: parent.horizontalCenter; height: 26; text: root.letter; color: root.on ? root.c.plate : root.ink; font.pixelSize: 22 }
        }
        Row {
            height: parent.height
            Dot { id: name; t: root.t; height: 36; width: Math.min(implicitWidth, Math.max(0, root.width - 100)); text: root.app.name; color: root.ink }
            Dot { t: root.t; height: 36; visible: root.on; text: "_"; color: root.c.onPlateAcid }
        }
        Dot { t: root.t; height: 36; readonly property real room: root.width - x - 20; visible: room > 60; width: Math.min(implicitWidth, room); text: Apps.title(root.w); color: root.on ? root.c.onPlateSub : root.c.grey }
    }
}
