import QtQuick
import Quickshell
import qs.services

// The emblem of an app; a program without one of ours brings its own icon, and one without any gets a sheet of paper.
Item {
    id: root
    required property var t
    property var w: null
    property var app: Apps.of(w)
    property color ink
    property int size: 36
    width: size; height: size
    Image {
        id: icon
        anchors.fill: parent
        source: root.app.emblem ? root.t.icons + root.app.emblem + ".svg" : root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
        sourceSize: Qt.size(width, height)
    }
    Sign { visible: !icon.source.toString(); anchors.centerIn: parent; name: "file"; size: root.size * 0.9; ink: root.ink }
}
