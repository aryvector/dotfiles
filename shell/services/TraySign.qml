import QtQuick
import QtQuick.Effects
import Quickshell

// An app in the tray or in a bar: one solid shape without a tile, as the framed icons of a theme are too fine at this size. `app` is
// Apps.ofTray(item). A program without a drawing of ours brings its own icon, without its colours.
Item {
    id: root
    property var app
    property color ink
    property color lit          // the dot when it wants attention
    property bool on: false
    implicitWidth: 28
    implicitHeight: 28

    Image {
        anchors.centerIn: parent
        width: root.width * 5 / 7; height: width
        visible: root.app.emblem
        source: visible ? `signs/${root.app.emblem}${root.ink.hslLightness < 0.5 ? "-ink" : ""}.svg` : ""
        sourceSize: Qt.size(width, height)
    }
    Image {
        id: icon
        anchors.centerIn: parent
        width: root.width * 5 / 7; height: width
        visible: !root.app.emblem
        source: !visible ? "" : root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
        sourceSize: Qt.size(width, height)
        layer { enabled: visible; effect: MultiEffect { saturation: -1 } }
    }
    Text {
        anchors.centerIn: parent
        visible: !root.app.emblem && !icon.source.toString()
        text: (root.app.name[0] ?? "").toLowerCase()
        color: root.ink
        font { family: "JetBrains Mono"; pixelSize: root.width * 17 / 28; bold: true }
    }
    Rectangle { visible: root.on; anchors { centerIn: parent; horizontalCenterOffset: 9; verticalCenterOffset: -9 } width: 8; height: 8; radius: 4; color: root.lit }
}
