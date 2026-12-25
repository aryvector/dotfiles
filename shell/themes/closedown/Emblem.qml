import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.services

// An app: the lamp of the card with its sign in it. `bare` leaves out the tile round it, `dim` turns the lamp down.
Item {
    id: root
    property var t
    property var w: null
    property var app: Apps.of(w)
    property bool bare: true
    property bool dim: false
    property bool on: false
    readonly property bool round: bare && t.icons === t.dir + "icons/"    // icons of another theme stay as they are
    implicitWidth: 28
    implicitHeight: 28
    opacity: dim ? 0.5 : 1

    ClippingRectangle {
        anchors.fill: parent
        visible: root.app.emblem
        radius: root.round ? width / 2 : 0
        color: "transparent"
        Image {
            readonly property real k: root.round ? root.width / 48 : root.width / 64
            x: root.round ? -8 * k : 0; y: root.round ? -4 * k : 0
            width: 64 * k; height: 64 * k
            source: root.app.emblem ? root.t.icons + root.app.emblem + (root.on ? "-on" : "") + ".svg" : ""
            sourceSize: Qt.size(Math.round(2 * width), Math.round(2 * height))
            mipmap: true
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: !root.app.emblem
        radius: root.round ? width / 2 : 0
        color: root.on ? root.t.dark.acc : root.t.dark.slab
        Image {
            id: icon
            anchors { fill: parent; margins: parent.width * 0.19 }
            source: root.app.emblem ? "" : root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
            sourceSize: Qt.size(2 * width, 2 * height)
            mipmap: true
            layer { enabled: true; effect: MultiEffect { saturation: -1; contrast: 0.4 } }
        }
        Anton { visible: !icon.source.toString(); t: root.t; anchors.centerIn: parent; text: root.app.name[0]?.toUpperCase() ?? ""; color: "#0a0a08"; font.pixelSize: parent.height * 0.7 }
    }
}
