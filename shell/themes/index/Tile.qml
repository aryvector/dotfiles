import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// An app on its tile: the one of a window, or any other from services/Apps.qml.
Rectangle {
    id: root
    required property var s
    property var w: null
    property bool on: false
    property bool bare: false        // without the line around it
    property var app: Apps.of(w)
    // Only this theme's icons have a second set for paper. In a mix the icons are somebody else's.
    function kind() { return (s.light && s.icons.endsWith("/index/icons/") ? "-paper" : "") + (on ? "-on" : "") }      // a function: asked anew, also while the theme changes
    implicitWidth: 40
    implicitHeight: 40
    color: s.light ? s.card : s.tile
    border { width: bare && !on ? 0 : 1; color: on ? s.acc : s.line }

    Image {
        anchors { fill: parent; margins: root.bare ? 0 : 1 }
        visible: root.app.emblem
        source: visible ? root.s.icons + root.app.emblem + root.kind() + ".svg" : ""
        sourceSize: Qt.size(width, height)
    }
    Image {
        id: icon
        visible: !root.app.emblem
        anchors { fill: parent; margins: root.bare ? 1 : parent.width * 0.2 }
        source: root.app.emblem ? "" : root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
        sourceSize: Qt.size(width, height)
        layer { enabled: visible; effect: MultiEffect { saturation: -1 } }
    }
    Mono {
        visible: !root.app.emblem && !icon.source.toString()
        s: root.s
        anchors.centerIn: parent
        color: root.on ? root.s.accText : root.s.fg
        font { pixelSize: root.height * 0.5; bold: true }
        text: (root.app.name[0] ?? "").toLowerCase()
    }
}
