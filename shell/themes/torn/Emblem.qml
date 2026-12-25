import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// An app: its sign without the tile, because it always lies on tape or on the wound here. `on`: on a plate of light.
Item {
    id: root
    property var t
    property var w: null
    property var app: Apps.of(w)
    property bool on: false
    property bool dim: false
    readonly property string folder: t.icons + (String(t.icons) === String(Qt.resolvedUrl("icons/")) ? "bare/" : "")    // icons of another theme stay as they are
    implicitWidth: 32
    implicitHeight: 32
    opacity: dim ? 0.55 : 1

    Image {
        anchors.fill: parent
        source: root.app.emblem ? root.folder + root.app.emblem + (root.on ? "-on" : "") + ".svg" : ""
        sourceSize: Qt.size(Math.round(2 * width), Math.round(2 * height))
        mipmap: true
    }
    Image {
        id: icon
        anchors.fill: parent
        source: root.app.emblem ? "" : root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
        sourceSize: Qt.size(2 * width, 2 * height)
        mipmap: true
        layer { enabled: icon.source.toString(); effect: MultiEffect { saturation: -1; contrast: 0.3 } }
    }
    Dot { visible: !root.app.emblem && !icon.source.toString(); t: root.t; anchors.centerIn: parent; text: root.app.name[0] ?? ""; color: root.on ? "#141414" : "#ffffff"; font.pixelSize: parent.height }
}
