import QtQuick
import Quickshell
import qs.services

// An app as a small sewn pillow: that of a window, or any other from services/Apps.qml. One without a drawing here wears
// its own icon on a plain pillow, or its first letter.
Item {
    id: root
    required property var t
    required property var c
    property var w: null
    property var app: Apps.of(w)
    readonly property string own: app.emblem ? "" : app.source ?? (app.icon ? Quickshell.iconPath(app.icon, true) : "")
    implicitWidth: 64
    implicitHeight: width

    Image {
        anchors.fill: parent
        visible: root.app.emblem
        source: visible ? root.t.icons + root.app.emblem + ".svg" : ""
        sourceSize: Qt.size(width, height)
    }
    Rectangle {
        visible: !root.app.emblem
        anchors { fill: parent; margins: parent.width * 0.04 }
        radius: width * 0.34
        color: root.c.cloth0
        border { width: Math.max(2, root.width * 0.055); color: root.c.line }
        Image {
            anchors { fill: parent; margins: parent.width * 0.18 }
            visible: root.own
            source: root.own
            sourceSize: Qt.size(width, height)
        }
        Big { t: root.t; visible: !root.own; anchors.centerIn: parent; text: root.app.name[0]?.toLowerCase() ?? "?"; color: root.c.fg; font.pixelSize: parent.height * 0.62 }
    }
}
