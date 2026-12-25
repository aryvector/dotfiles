import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// An app as one koma: an ink square with the app in paper. Lit, its ground is red. Programs without a drawing of ours
// bring their own icon, forced to paper.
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
        color: root.on ? root.t.dark.acc : root.t.dark.bg
        border { width: Math.max(1, root.width / 32); color: root.t.dark.fg }
        Image {
            id: icon
            anchors { fill: parent; margins: parent.width * 0.17 }
            source: root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
            sourceSize: Qt.size(width, height)
            layer { enabled: true; effect: MultiEffect { saturation: -1; brightness: 0.25; colorization: 0.5; colorizationColor: root.t.dark.fg } }
        }
        Mono { visible: !icon.source.toString(); t: root.t; anchors.centerIn: parent; text: root.app.name[0]?.toLowerCase() ?? ""; color: root.t.dark.fg; font { pixelSize: parent.height * 0.6; bold: true } }
    }
}
