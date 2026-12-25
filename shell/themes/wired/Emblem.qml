import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// An app in two tones on a grid of 32, without a ground. Programs without a drawing of ours bring their own icon, on the
// same grid and in the same light.
Item {
    id: root
    required property var t
    required property var c
    property var w: null
    property bool on: false         // it stands on the lit ground
    property bool ink: c.bg.toString() !== t.dark.bg      // by day it is ink
    property var app: Apps.of(w)
    implicitWidth: 32
    implicitHeight: 32

    Image {
        anchors.fill: parent
        visible: root.app.emblem
        source: visible ? `${root.t.dir}nodes/${root.app.emblem}${root.ink !== root.on ? "-light" : ""}.svg` : ""
        sourceSize: Qt.size(width, height)
    }
    Item {
        visible: !root.app.emblem
        anchors.fill: parent
        Image {
            id: icon
            anchors { fill: parent; margins: parent.width * 0.06 }
            source: root.app.source ?? (root.app.icon ? Quickshell.iconPath(root.app.icon, true) : "")
            sourceSize: Qt.size(32, 32)
            smooth: false
            layer { enabled: true; smooth: false; effect: MultiEffect { brightness: root.ink !== root.on ? -0.2 : 0.2; colorization: 1; colorizationColor: root.on ? root.c.onAcc : root.c.tone } }
        }
        Rectangle {
            visible: !icon.source.toString()
            anchors.fill: parent
            color: "transparent"
            border { width: Math.max(1, root.width / 32); color: root.on ? root.c.onAcc : root.c.dim }
            Dot { t: root.t; anchors.centerIn: parent; text: root.app.name[0]?.toLowerCase() ?? ""; color: root.on ? root.c.onAcc : root.c.acc; font.pixelSize: Math.max(16, 16 * Math.floor(parent.height / 26)) }
        }
    }
}
