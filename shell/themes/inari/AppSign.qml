import QtQuick
import qs.services

// The sign of a program, in one colour. One we have no drawing for brings its own icon, without its colours.
Item {
    id: root
    required property var t
    property var w: null
    property var app: Apps.of(w)
    property color ink
    property int size: 36
    width: size; height: size
    TraySign { anchors.centerIn: parent; width: root.size * 1.4; height: width; app: root.app; ink: root.ink }
}
