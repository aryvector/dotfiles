import QtQuick

// The name of a key in a box.
Rectangle {
    id: root
    required property var s
    property string text
    property color ink: s.fg
    property color edge: s.muted
    property int size: 15
    implicitWidth: label.implicitWidth + 14
    width: Math.max(24, implicitWidth)
    height: 24
    color: "transparent"
    border { width: 1; color: edge }
    Mono { id: label; anchors.centerIn: parent; s: root.s; color: root.ink; font.pixelSize: root.size; text: root.text }
}
