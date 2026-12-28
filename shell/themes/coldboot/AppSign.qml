import QtQuick
import Quickshell
import qs.services

// The drawing of an app, 36 pixels large; a program without one of ours brings its own icon.
Item {
    id: root
    required property var t
    required property var c
    property var w: null
    property var app: Apps.of(w)
    property int size: 36
    width: size; height: size
    Image {
        id: icon
        anchors.fill: parent
        source: root.app.emblem ? root.t.icons + root.app.emblem + ".svg" : root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
        sourceSize: Qt.size(width, height)
    }
    Art { visible: !icon.source.toString(); anchors.centerIn: parent; name: "page"; size: root.size / 36 }
}
