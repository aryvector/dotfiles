import QtQuick
import Quickshell
import qs.services

// An app: its drawing, else its own icon, else its first letter on a daisy's yellow.
Item {
    id: root
    required property var t
    property var w: null
    property var app: Apps.of(w)
    property bool on: false        // on jam: with an edge of icing
    readonly property string own: app.emblem ? "" : app.source ?? (app.icon ? Quickshell.iconPath(app.icon, true) : "")
    implicitWidth: 48; implicitHeight: 48
    Image { anchors.fill: parent; source: root.app.emblem ? root.t.icons + root.app.emblem + (root.on ? "-on" : "") + ".svg" : root.own; sourceSize: Qt.size(width, height); fillMode: Image.PreserveAspectFit }
    Rectangle {
        visible: !root.app.emblem && !root.own
        anchors { fill: parent; margins: parent.width * .06 }
        radius: width / 2
        color: "#f5a92e"
        border { width: Math.max(2, root.width * .06); color: root.t.dark.ink }
        Big { t: root.t; anchors.centerIn: parent; text: root.app.name[0]?.toLowerCase() ?? "?"; color: root.t.dark.ink; font.pixelSize: parent.height * .6 }
    }
}
