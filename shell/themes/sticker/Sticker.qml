import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// An app as a die-cut sticker: the one of a window, or any other from services/Apps.qml. An app without a drawing gets its
// own icon with a white edge, or its first letter on a small card.
Item {
    id: root
    required property var t
    property var w: null
    property var app: Apps.of(w)
    readonly property var c: t.dark
    readonly property string own: app.emblem ? "" : app.source ?? (app.icon ? Quickshell.iconPath(app.icon, true) : "")
    implicitWidth: 64
    implicitHeight: 64

    Image {
        anchors.fill: parent
        visible: root.app.emblem
        source: visible ? root.t.icons + root.app.emblem + ".svg" : ""
        sourceSize: Qt.size(width, height)
    }
    Item {
        visible: root.own
        anchors.fill: parent
        // Drawn once: eight white copies behind the icon make the edge.
        layer.enabled: visible
        Image {
            id: icon
            anchors { fill: parent; margins: parent.width * 0.13 }
            source: root.own
            sourceSize: Qt.size(width, height)
            visible: false
        }
        Repeater {
            model: root.own ? 8 : 0
            MultiEffect {
                required property int index
                readonly property real by: root.width * 0.055
                x: icon.x + by * Math.cos(index * Math.PI / 4); y: icon.y + by * Math.sin(index * Math.PI / 4)
                width: icon.width; height: icon.height
                source: icon
                brightness: 1
            }
        }
        Image { anchors.fill: icon; source: icon.source; sourceSize: icon.sourceSize }
    }
    Rectangle {
        visible: !root.app.emblem && !root.own
        anchors { fill: parent; margins: parent.width * 0.08 }
        radius: width * 0.2
        color: root.c.white
        Rectangle {
            anchors { fill: parent; margins: parent.width * 0.08 }
            radius: width * 0.16
            color: root.c.blue
            border { width: Math.max(1.5, root.width * 0.04); color: root.c.ink }
            Mono { t: root.t; anchors.centerIn: parent; text: root.app.name[0]?.toLowerCase() ?? "?"; color: root.c.ink; font { pixelSize: parent.height * 0.66; bold: true } }
        }
    }
}
