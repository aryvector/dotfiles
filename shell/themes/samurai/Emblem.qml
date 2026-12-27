import QtQuick
import Quickshell
import qs.services

// An app: the one of a window, or any other from services/Apps.qml.
Item {
    id: root
    required property var s
    property var w: null
    property bool on: false
    property var app: Apps.of(w)
    readonly property bool known: !!app.emblem || !!icon.source.toString()
    implicitWidth: 36
    implicitHeight: 36
    Image {
        anchors.fill: parent
        visible: !!root.app.emblem
        source: visible ? root.s.icons + root.app.emblem + (root.on ? "-on" : "") + ".svg" : ""
        sourceSize: Qt.size(2 * width, 2 * height)
        mipmap: true
    }
    Image {
        id: icon
        visible: !root.app.emblem
        anchors { fill: parent; margins: parent.width * 0.04 }
        source: root.app.emblem ? "" : root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
        sourceSize: Qt.size(2 * width, 2 * height)
        mipmap: true
    }
    Lean {
        visible: !root.known
        anchors.fill: parent
        by: 0.12 * width
        fill: root.s.acc
        Big { s: root.s; anchors.centerIn: parent; color: root.s.onRed; font.pixelSize: root.height * 0.62; text: (root.app.name[0] ?? "").toLowerCase() }
    }
}
