import QtQuick

// A key, or with `button` something to press. Lit is what is chosen; under the mouse it only gets a tint.
Rectangle {
    id: root
    property var t
    property string text
    property color ink
    property color ground: "transparent"
    property color back: "#000000"          // its letters when it is lit
    property int size: 24
    property int pad: 8
    property bool on: false
    property bool button: false
    signal clicked
    implicitWidth: Math.max(height, label.implicitWidth + 2 * pad)
    width: implicitWidth
    height: size + 8
    color: on ? ink : press.containsMouse ? Qt.alpha(ink, 0.25) : ground
    border { width: 2; color: ink }
    Dot { id: label; t: root.t; width: Math.min(implicitWidth, root.width - 2 * root.pad); x: (parent.width - width) / 2; height: parent.height - 2; text: root.text; font.pixelSize: root.size; color: root.on ? root.back : root.ink }
    MouseArea { id: press; anchors.fill: parent; enabled: root.button; hoverEnabled: enabled; onClicked: root.clicked() }
}
