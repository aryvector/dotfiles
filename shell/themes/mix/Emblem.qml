import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// An app on a pixel plate, lit when it is on. Programs without a drawing of ours bring their own icon, in the blues of the theme.
Item {
    id: root
    required property var t
    property var w: null
    property bool on: false
    property var app: Apps.of(w)
    implicitWidth: 32
    implicitHeight: 32

    Image {
        anchors.fill: parent
        visible: root.app.emblem
        source: visible ? root.t.icons + root.app.emblem + (root.on ? "-on" : "") + ".svg" : ""
        sourceSize: Qt.size(width, height)
    }
    Rectangle {
        visible: !root.app.emblem
        anchors.fill: parent
        color: root.on ? root.t.dark.lit : root.t.dark.bg
        border { width: Math.max(1, Math.round(root.width / 32)); color: root.t.dark.acc }
        Image {
            id: icon
            anchors { fill: parent; margins: parent.width * 0.17 }
            source: root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
            sourceSize: Qt.size(width, height)
            layer { enabled: true; effect: MultiEffect { saturation: -1; brightness: 0.25; colorization: 0.5; colorizationColor: root.on ? root.t.dark.deep : root.t.dark.acc } }
        }
        Hand { size: root.width < 44 ? 14 : 24; visible: !icon.source.toString(); anchors.centerIn: parent; text: root.app.name[0] ?? ""; color: root.on ? root.t.dark.ink : root.t.dark.fg }
    }
}
