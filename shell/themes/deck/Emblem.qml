import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// An app as a glyph in a bracketed frame: the one of a window, or any other from services/Apps.qml. Any app without a
// glyph gets its own icon in grey in the same frame.
Item {
    id: root
    required property var k
    property var w: null
    property bool on: false
    property bool bare: false      // without the frame, for the tray
    property var app: Apps.of(w)
    readonly property bool extra: app.emblem === "faugus" || app.name === "faugus"      // no other theme draws it
    readonly property string glyph: extra ? "faugus" : app.emblem
    readonly property bool own: extra || k.icons === k.dir + "icons/"
    property bool light: String(k.c.bg) !== String(k.dark.bg)
    implicitWidth: 32
    implicitHeight: 32

    Image {
        anchors.fill: parent
        visible: root.glyph
        // Icons of another theme in a mix have one look only.
        source: visible ? (root.own ? root.k.dir + "icons/" : root.k.icons) + root.glyph + (root.own && root.bare ? "-bare" : root.on ? "-on" : "") + (root.own && root.light ? "-light" : "") + ".svg" : ""
        sourceSize: Qt.size(width, height)
    }
    Rectangle {
        visible: !root.glyph
        anchors { fill: parent; margins: root.width * 0.03 }
        color: root.bare ? "transparent" : root.on ? root.k.c.lit : root.k.c.card
        border { width: root.bare ? 0 : 1; color: root.k.c.line }
        Bracket { visible: !root.bare; anchors.fill: parent; ink: root.k.c.acc; arm: root.width * 0.2; thick: Math.max(1, root.width * 0.04) }
        Image {
            id: icon
            anchors { fill: parent; margins: root.width * (root.bare ? 0.1 : 0.2) }
            source: root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
            sourceSize: Qt.size(width, height)
            layer { enabled: true; effect: MultiEffect { saturation: -1 } }
        }
        Mono {
            visible: !icon.source.toString()
            k: root.k
            anchors.centerIn: parent
            text: root.app.name?.[0]?.toLowerCase() ?? "?"
            font { pixelSize: root.height * 0.55; bold: true }
        }
    }
}
