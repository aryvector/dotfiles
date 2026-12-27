import QtQuick
import Quickshell
import qs.services

// An app as a sticker: that of a window, or any other from services/Apps.qml. One without a drawing here has its own icon or
// its first letter on a cream one.
Item {
    id: root
    required property var t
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
        id: plain
        visible: !root.app.emblem
        anchors { fill: parent; margins: parent.width * 0.11 }
        radius: width * 0.24
        color: "#fbf6ea"
        border { width: Math.max(1, root.width / 64); color: "#c9bda3" }
        Image {
            anchors { fill: parent; margins: parent.width * 0.14 }
            visible: root.own
            source: root.own
            sourceSize: Qt.size(width, height)
        }
        Big { t: root.t; visible: !root.own; anchors.centerIn: parent; text: root.app.name[0]?.toLowerCase() ?? "?"; color: "#14183a"; font.pixelSize: parent.height * 0.56 }
    }
}
