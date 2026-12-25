import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// An app as a leaning black and white tile: the one of a window, or any other from services/Apps.qml.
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
    Slant {
        visible: !root.app.emblem
        lean: 0.15
        anchors { fill: parent; leftMargin: parent.width * 0.09; rightMargin: anchors.leftMargin; topMargin: parent.height * 0.03; bottomMargin: anchors.topMargin }
        Rectangle {
            anchors.fill: parent
            antialiasing: true
            color: root.on ? root.t.dark.acc : root.t.dark.bg
            border { width: root.width * 0.04; color: root.t.dark.fg }
        }
        Slant {
            lean: -0.15
            anchors { fill: parent; margins: parent.width * 0.18 }
            Image {
                id: icon
                anchors.fill: parent
                source: root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
                sourceSize: Qt.size(width, height)
                layer { enabled: true; effect: MultiEffect { saturation: -1 } }
            }
            Display {
                visible: !icon.source.toString()
                t: root.t
                anchors.centerIn: parent
                text: root.app.name[0]
                color: root.on ? root.t.dark.bg : root.t.dark.fg
                font.pixelSize: parent.height
            }
        }
    }
}
