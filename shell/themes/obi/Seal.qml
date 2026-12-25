import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// An app as a square seal print: the one of a window, or any other from services/Apps.qml. An app without a seal gets
// its own icon in a frame, or its first letter cut out of a block.
Item {
    id: root
    required property var t
    property var w: null
    property var app: Apps.of(w)
    property color ink: t.dark.fg      // what it is printed with
    property color ground: t.dark.bg   // what it is printed on
    implicitWidth: 32
    implicitHeight: 32

    Image {
        anchors.fill: parent
        visible: root.app.emblem
        // Only these seals exist in ink. Icons from another theme come as they are.
        source: visible ? root.t.icons + root.app.emblem + (root.t.icons === root.t.dir + "icons/" && root.ink.hslLightness < 0.5 ? "-ink" : "") + ".svg" : ""
        sourceSize: Qt.size(width, height)
    }
    Rectangle {
        visible: !root.app.emblem
        anchors { fill: parent; margins: parent.width * 0.03 }
        color: letter.visible ? root.ink : "transparent"
        border { width: Math.max(1.5, root.width * 0.04); color: root.ink }
        Image {
            id: icon
            anchors { fill: parent; margins: parent.width * 0.16 }
            source: root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
            sourceSize: Qt.size(width, height)
            layer { enabled: true; effect: MultiEffect { saturation: -1 } }
        }
        Serif {
            id: letter
            visible: !icon.source.toString()
            t: root.t
            anchors.centerIn: parent
            text: root.app.name[0]?.toUpperCase() ?? "?"
            color: root.ground
            font.pixelSize: parent.height * 0.8
        }
    }
}
