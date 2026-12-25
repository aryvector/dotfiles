import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// An app as a die-cut sticker: the one of a window, or any other from services/Apps.qml.
Item {
    id: root
    required property var s
    property var w: null
    property bool on: false
    property var app: Apps.of(w)
    implicitWidth: 34
    implicitHeight: 34

    Image {
        anchors.fill: parent
        visible: root.app.emblem
        source: visible ? root.s.icons + root.app.emblem + (root.on ? "-on" : "") + ".svg" : ""
        sourceSize: Qt.size(width, height)
    }
    // Every other app is printed on a round one.
    Rectangle {
        visible: !root.app.emblem
        anchors { fill: parent; margins: parent.width * 0.08 }
        radius: width / 2
        color: root.s.black
        border { width: parent.width * 0.05; color: "#ffffff" }
        Rectangle {
            anchors { fill: parent; margins: parent.width * 0.11 }
            radius: width / 2
            color: root.on ? root.s.acc : root.s.paper
            Image {
                id: icon
                anchors { fill: parent; margins: parent.width * 0.16 }
                source: root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
                sourceSize: Qt.size(width, height)
                layer { enabled: true; effect: MultiEffect { saturation: -1; contrast: 0.3 } }
            }
            Dela {
                visible: !icon.source.toString()
                s: root.s
                anchors.centerIn: parent
                text: root.app.name[0]
                color: root.s.black
                font.pixelSize: parent.height * 0.6
            }
        }
    }
}
