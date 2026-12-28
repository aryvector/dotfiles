import QtQuick

// On: a red plate. Off: an empty one.
Slab {
    required property var c
    property bool on: false
    implicitWidth: 30; implicitHeight: 26
    width: 30; height: 26
    lean: 8
    fill: on ? c.lit : "transparent"
    ink: on ? c.lit : c.muted; thick: 2.4
}
