import QtQuick

// A button. In the accent it is the one that Enter presses, or it is on.
Rectangle {
    id: root
    required property var s
    property string text
    property bool on: false
    readonly property bool lit: on || press.containsMouse
    signal clicked
    implicitWidth: label.implicitWidth + 26
    width: implicitWidth
    height: 32
    color: press.containsMouse ? Qt.alpha(s.acc, 0.12) : "transparent"
    border { width: 1; color: lit ? s.acc : s.muted }
    Mono { id: label; anchors.centerIn: parent; width: Math.min(implicitWidth, root.width - 12); s: root.s; color: root.lit ? root.s.accText : root.s.muted; font.pixelSize: 16; text: root.text }
    MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
