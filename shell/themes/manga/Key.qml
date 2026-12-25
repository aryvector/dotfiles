import QtQuick

// A key in a box, or a button.
Rectangle {
    id: root
    required property var s
    property string text
    property bool on: false
    property bool button: false
    property int size: 16
    property color ink: s.fg
    signal clicked
    implicitWidth: label.implicitWidth + 26
    width: implicitWidth
    height: size + 18
    color: on || press.containsMouse ? s.acc : "transparent"
    border { width: 3; color: (on || press.containsMouse) && s.bg === s.black ? s.acc : ink }
    Dela { id: label; anchors.centerIn: parent; s: root.s; color: root.on || press.containsMouse ? root.s.black : root.ink; font.pixelSize: root.size; text: root.text }
    MouseArea { id: press; anchors.fill: parent; enabled: root.button; hoverEnabled: enabled; onClicked: root.clicked() }
}
