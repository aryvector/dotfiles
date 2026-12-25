import QtQuick

// The name of a key in a box.
Rectangle {
    id: root
    required property var s
    property string text
    property color ink: s.fg
    property color edge: s.muted
    width: Math.max(24, label.implicitWidth + 14)
    height: 24
    color: "transparent"
    border { width: 1; color: edge }
    Mono { id: label; anchors.centerIn: parent; s: root.s; color: root.ink; font.pixelSize: 14; text: root.text }
}
