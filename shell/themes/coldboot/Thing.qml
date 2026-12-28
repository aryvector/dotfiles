import QtQuick
import Quickshell
import qs.services

// What stands before a name: a drawing of art/, the emblem of a program, or the icon it brings, in pixels like the rest.
Item {
    id: root
    required property var t
    property string art
    property var app: null
    property int size: 72
    readonly property string own: art || app?.emblem ? "" : app?.source ?? (app?.icon ? Quickshell.iconPath(app.icon, true) : "")
    width: size; height: size
    Art { visible: name; anchors.centerIn: parent; name: root.art || (root.app && !root.app.emblem && !root.own ? "page" : ""); size: root.size / 36 }
    Image { anchors.fill: parent; source: !root.art && root.app?.emblem ? root.t.icons + root.app.emblem + ".svg" : ""; sourceSize: Qt.size(root.size, root.size) }
    Image { anchors.centerIn: parent; width: 2 * Math.round(root.size * 0.44); height: width; source: root.own; sourceSize: Qt.size(width / 2, height / 2); smooth: false }
}
