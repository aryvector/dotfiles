import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// An app as one solid shape in ink: the one of a window, or any other from services/Apps.qml. Any app without a shape
// gets its own icon, in grey.
Item {
    id: root
    required property var k
    property var w: null
    property bool paper: false     // what it stands on
    property var app: Apps.of(w)
    readonly property bool extra: app.emblem === "faugus" || app.name === "faugus"      // no other theme draws it
    readonly property string glyph: extra ? "faugus" : app.emblem
    implicitWidth: 32
    implicitHeight: 32

    Image {
        anchors.fill: parent
        visible: root.glyph
        source: visible ? (root.extra ? root.k.dir + "icons/" : root.k.icons) + root.glyph + (root.paper ? "-on" : "") + ".svg" : ""
        sourceSize: Qt.size(width, height)
    }
    Image {
        id: icon
        visible: !root.glyph
        anchors { fill: parent; margins: root.width * 0.06 }
        source: root.glyph ? "" : root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
        sourceSize: Qt.size(width, height)
        layer { enabled: visible; effect: MultiEffect { saturation: -1 } }
    }
    Rectangle {
        visible: !root.glyph && !icon.source.toString()
        anchors { fill: parent; margins: root.width * 0.06 }
        radius: width / 2
        color: root.paper ? root.k.dark.bg : root.k.dark.fg
        Brush { k: root.k; anchors.centerIn: parent; text: root.app.name?.[0]?.toLowerCase() ?? "?"; color: root.paper ? root.k.dark.fg : root.k.dark.bg; font.pixelSize: root.height * 0.6 }
    }
}
